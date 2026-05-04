"""
Blinkit scraper — scrapes their website search.
Blinkit uses a React SPA but has internal API endpoints.
"""
import httpx
import re
import logging
from bs4 import BeautifulSoup
from .base import PriceEntry, parse_quantity

logger = logging.getLogger(__name__)

# Blinkit's internal search API (discovered from network tab)
SEARCH_API = "https://blinkit.com/v6/search/products"
SEARCH_HTML = "https://blinkit.com/s/"

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
    "Accept": "application/json, text/html, */*;q=0.8",
    "Accept-Language": "en-US,en;q=0.9",
    "Referer": "https://blinkit.com/",
    "app_client": "consumer_web",
    "web_app_version": "1008010",
    "rn_bundle_version": "1008010",
}


async def scrape(query: str, limit: int = 8) -> list[PriceEntry]:
    """Scrape Blinkit search results."""
    results = []
    try:
        async with httpx.AsyncClient(timeout=15, follow_redirects=True) as client:
            # Try the internal API first
            try:
                api_params = {"q": query, "size": limit}
                resp = await client.get(SEARCH_API, params=api_params, headers=HEADERS)
                if resp.status_code == 200:
                    data = resp.json()
                    products = (data.get("products", []) or 
                               data.get("data", {}).get("products", []) or [])
                    for p in products[:limit]:
                        entry = _parse_api_product(p)
                        if entry:
                            results.append(entry)
            except Exception as e:
                logger.debug(f"Blinkit API failed: {e}")

            # Fallback: try HTML scraping
            if not results:
                try:
                    resp = await client.get(
                        SEARCH_HTML,
                        params={"q": query},
                        headers={**HEADERS, "Accept": "text/html,*/*"}
                    )
                    resp.raise_for_status()
                    soup = BeautifulSoup(resp.text, "lxml")
                    results = _parse_html(soup, limit)
                except Exception as e:
                    logger.debug(f"Blinkit HTML fallback failed: {e}")

    except Exception as e:
        logger.error(f"Blinkit scrape error: {e}")

    return results


def _parse_api_product(p: dict) -> PriceEntry | None:
    """Parse a product from Blinkit's API response."""
    try:
        name = p.get("name", "") or p.get("product_name", "")
        if not name:
            return None

        price = float(p.get("price", 0) or p.get("offer_price", 0))
        mrp = float(p.get("mrp", 0) or p.get("max_price", 0))
        if price <= 0:
            price = mrp
        if price <= 0:
            return None
        mrp_val = mrp if mrp > price else None

        unit_str = p.get("unit", "") or p.get("quantity", "") or ""
        qty_val, base_unit, display_qty = parse_quantity(f"{name} {unit_str}")
        if qty_val <= 0:
            qty_val = 1
            base_unit = "unit"
        price_per_unit = price / qty_val

        img = p.get("image_url", "") or p.get("thumbnail", "")
        brand = p.get("brand", "") or ""
        slug = p.get("slug", "") or p.get("url_key", "")
        product_url = f"https://blinkit.com/prn/{slug}" if slug else f"https://blinkit.com/s/?q={name}"
        in_stock = p.get("in_stock", True)

        return PriceEntry(
            platform_id="blinkit",
            platform_name="Blinkit",
            product_name=name,
            price=price,
            mrp=mrp_val,
            quantity=qty_val,
            display_quantity=display_qty,
            unit=base_unit,
            price_per_unit=price_per_unit,
            in_stock=bool(in_stock),
            image_url=img,
            product_url=product_url,
            brand=brand,
        )
    except Exception:
        return None


def _parse_html(soup: BeautifulSoup, limit: int) -> list[PriceEntry]:
    """Fallback: parse search HTML for product cards."""
    entries = []
    # Blinkit uses data attributes and specific class patterns
    cards = soup.select('[data-testid="plp-product"], .Product__UpdatedPlpProductContainer-sc, div[role="button"]')
    
    for card in cards[:limit]:
        try:
            name_el = card.select_one('[data-testid="plp-product-name"], .Product__UpdatedPlpProductName')
            if not name_el:
                # Broader: any prominent text
                name_el = card.select_one('div[class*="Name"], div[class*="name"]')
            if not name_el:
                continue
            name = name_el.get_text(strip=True)

            # Price
            price = 0
            for el in card.find_all(string=re.compile(r'₹')):
                m = re.search(r'₹\s*([\d,]+)', str(el))
                if m:
                    price = float(m.group(1).replace(',', ''))
                    break
            if price <= 0:
                continue

            qty_val, base_unit, display_qty = parse_quantity(name)
            price_per_unit = price / qty_val if qty_val > 0 else price

            img_el = card.select_one('img')
            img_url = (img_el.get('src', '') or img_el.get('data-src', '')) if img_el else ''

            entries.append(PriceEntry(
                platform_id="blinkit",
                platform_name="Blinkit",
                product_name=name,
                price=price,
                mrp=None,
                quantity=qty_val,
                display_quantity=display_qty,
                unit=base_unit,
                price_per_unit=price_per_unit,
                in_stock=True,
                image_url=img_url,
                product_url="",
                brand="",
            ))
        except Exception:
            continue

    return entries
