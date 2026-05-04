"""
GrocerEase Price Comparison Backend
FastAPI server that scrapes real prices from Indian e-commerce platforms.
"""
import asyncio
import logging
import time
from typing import Optional
from fastapi import FastAPI, Query
from fastapi.middleware.cors import CORSMiddleware

from scrapers import bigbasket, jiomart, amazon, flipkart, blinkit, zepto, swiggy, google_shopping
from scrapers.base import PriceEntry

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s"
)
logger = logging.getLogger("grocerease")

app = FastAPI(
    title="GrocerEase Price API",
    description="Real-time grocery price comparison across Indian e-commerce platforms",
    version="1.0.0",
)

# Allow Flutter web app (localhost) to call this API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, restrict to your domain
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Simple in-memory cache: key -> (timestamp, results)
_cache: dict[str, tuple[float, list[dict]]] = {}
CACHE_TTL = 300  # 5 minutes


SCRAPERS = {
    "bigbasket": ("BigBasket", bigbasket.scrape),
    "jiomart": ("JioMart", jiomart.scrape),
    "amazon": ("Amazon", amazon.scrape),
    "flipkart": ("Flipkart Grocery", flipkart.scrape),
    "blinkit": ("Blinkit", blinkit.scrape),
    "zepto": ("Zepto", zepto.scrape),
    "swiggy": ("Swiggy Instamart", swiggy.scrape),
    "google_shopping": ("Google Shopping", google_shopping.scrape),
}


@app.get("/")
async def root():
    return {
        "service": "GrocerEase Price API",
        "version": "1.0.0",
        "endpoints": {
            "/prices": "GET - Compare prices across platforms",
            "/platforms": "GET - List supported platforms",
            "/health": "GET - Health check",
        }
    }


@app.get("/health")
async def health():
    return {"status": "ok", "timestamp": time.time()}


@app.get("/platforms")
async def list_platforms():
    return {
        "platforms": [
            {"id": pid, "name": name}
            for pid, (name, _) in SCRAPERS.items()
        ]
    }


@app.get("/prices")
async def get_prices(
    query: str = Query(..., description="Item name to search for", min_length=1),
    platforms: Optional[str] = Query(
        None,
        description="Comma-separated platform IDs to search (default: all). E.g., bigbasket,amazon,flipkart"
    ),
    limit: int = Query(5, description="Max results per platform", ge=1, le=20),
):
    """
    Search for grocery prices across e-commerce platforms.
    Returns results sorted by price-per-unit (cheapest first).
    """
    cache_key = f"{query.lower().strip()}|{platforms or 'all'}|{limit}"
    
    # Check cache
    if cache_key in _cache:
        ts, cached = _cache[cache_key]
        if time.time() - ts < CACHE_TTL:
            logger.info(f"Cache hit for '{query}'")
            return _build_response(query, cached, from_cache=True)

    # Determine which platforms to scrape
    if platforms:
        platform_ids = [p.strip() for p in platforms.split(",")]
    else:
        platform_ids = list(SCRAPERS.keys())

    # Scrape all platforms concurrently
    tasks = []
    active_platforms = []
    for pid in platform_ids:
        if pid in SCRAPERS:
            _, scrape_fn = SCRAPERS[pid]
            tasks.append(_safe_scrape(pid, scrape_fn, query, limit))
            active_platforms.append(pid)

    logger.info(f"Scraping {len(tasks)} platforms for '{query}'...")
    start = time.time()
    
    all_results = await asyncio.gather(*tasks)
    
    elapsed = time.time() - start
    logger.info(f"Scraping completed in {elapsed:.1f}s")

    # Flatten results
    flat: list[dict] = []
    platform_status: dict[str, dict] = {}
    
    for pid, entries in zip(active_platforms, all_results):
        name = SCRAPERS[pid][0]
        if entries:
            platform_status[pid] = {
                "name": name,
                "status": "ok",
                "count": len(entries),
            }
            for entry in entries:
                flat.append(entry.to_dict())
        else:
            platform_status[pid] = {
                "name": name,
                "status": "no_results",
                "count": 0,
                "search_url": _get_search_url(pid, query),
            }

    # Sort by price_per_unit (cheapest first), out-of-stock at bottom
    flat.sort(key=lambda x: (
        0 if x["in_stock"] else 1,
        x["price_per_unit"]
    ))

    # Cache the results
    _cache[cache_key] = (time.time(), flat)

    return _build_response(query, flat, platform_status=platform_status, elapsed=elapsed)


async def _safe_scrape(platform_id: str, scrape_fn, query: str, limit: int) -> list[PriceEntry]:
    """Run a scraper with error handling and timeout."""
    try:
        return await asyncio.wait_for(scrape_fn(query, limit), timeout=20)
    except asyncio.TimeoutError:
        logger.warning(f"{platform_id} scraper timed out")
        return []
    except Exception as e:
        logger.error(f"{platform_id} scraper failed: {e}")
        return []


def _build_response(query: str, results: list[dict], platform_status: dict = None,
                    elapsed: float = 0, from_cache: bool = False):
    return {
        "query": query,
        "total_results": len(results),
        "results": results,
        "platform_status": platform_status or {},
        "elapsed_seconds": round(elapsed, 2),
        "from_cache": from_cache,
    }


def _get_search_url(platform_id: str, query: str) -> str:
    """Generate a direct search URL for platforms that returned no results."""
    from urllib.parse import quote
    q = quote(query)
    urls = {
        "bigbasket": f"https://www.bigbasket.com/ps/?q={q}",
        "jiomart": f"https://www.jiomart.com/search/{q}",
        "amazon": f"https://www.amazon.in/s?k={q}&i=nowstore",
        "flipkart": f"https://www.flipkart.com/search?q={q}&marketplace=GROCERY",
        "blinkit": f"https://blinkit.com/s/?q={q}",
        "zepto": f"https://www.zeptonow.com/search?query={q}",
        "swiggy": f"https://www.swiggy.com/instamart/search?query={q}",
    }
    return urls.get(platform_id, "")


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000, log_level="info")
