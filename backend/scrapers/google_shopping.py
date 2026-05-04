"""
Google Shopping scraper — scrapes Google Shopping search results.
This is more reliable than individual platform scraping since Google
aggregates prices from many Indian retailers.
"""
import httpx
import re
import json
import logging
from bs4 import BeautifulSoup
from .base import PriceEntry, parse_quantity

logger = logging.getLogger(__name__)

SEARCH_URL = "https://www.google.com/search"

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8",
    "Accept-Language": "en-IN,en-US;q=0.9,en;q=0.8",
    "Accept-Encoding": "gzip, deflate, br",
    "Sec-Fetch-Dest": "document",
    "Sec-Fetch-Mode": "navigate",
    "Sec-Fetch-Site": "none",
    "Sec-Fetch-User": "?1",
}

# Map common retailer names to our platform IDs
RETAILER_MAP = {
    "bigbasket": "bigbasket",
    "big basket": "bigbasket",
    "bb.com": "bigbasket",
    "jiomart": "jiomart",
    "jio mart": "jiomart",
    "amazon": "amazon",
    "amazon.in": "amazon",
    "flipkart": "flipkart",
    "blinkit": "blinkit",
    "zepto": "zepto",
    "zeptonow": "zepto",
    "swiggy": "swiggy",
    "instamart": "swiggy",
    "dmart": "dmart",
    "grofers": "blinkit",
    "nature's basket": "bigbasket",
}

PLATFORM_NAMES = {
    "bigbasket": "BigBasket",
    "jiomart": "JioMart",
    "amazon": "Amazon",
    "flipkart": "Flipkart",
    "blinkit": "Blinkit",
    "zepto": "Zepto",
    "swiggy": "Swiggy Instamart",
    "dmart": "DMart",
}


async def scrape(query: str, limit: int = 12) -> list[PriceEntry]:
    """Scrape Google Shopping results for Indian grocery items."""
    results = []
    try:
        params = {
            "q": f"{query} price buy online india grocery",
            "tbm": "shop",
            "gl": "in",
            "hl": "en",
        }
        async with httpx.AsyncClient(
            timeout=15,
            follow_redirects=True,
            headers=HEADERS,
        ) as client:
            resp = await client.get(SEARCH_URL, params=params)
            if resp.status_code != 200:
                logger.warning(f"Google Shopping returned {resp.status_code}")
                return results

            html = resp.text

        soup = BeautifulSoup(html, "lxml")

        # Google Shopping result cards
        # Multiple possible selectors (Google changes frequently)
        cards = soup.select('.sh-dgr__grid-result, .sh-dlr__list-result, [data-docid]')
        if not cards:
            # Try alternate selectors
            cards = soup.select('.sh-pr__product-results-grid .sh-dgr__content')
        if not cards:
            cards = soup.select('[data-hveid] .sh-dgr__content, .commercial-unit-desktop-rhs .pla-unit')

        for card in cards[:limit]:
            try:
                entry = _parse_shopping_card(card)
                if entry:
                    results.append(entry)
            except Exception as e:
                logger.debug(f"Google Shopping parse error: {e}")
                continue

        # Also try parsing structured data from script tags
        if not results:
            results = _parse_structured_data(soup, limit)

    except Exception as e:
        logger.error(f"Google Shopping scrape error: {e}")

    return results


def _parse_shopping_card(card) -> PriceEntry | None:
    """Parse a single Google Shopping result card."""
    # Product name
    name_el = (card.select_one('.Xjkr3b, .tAxDx, .EI11Pd, .sh-dgr__content .translate-content') or
               card.select_one('h3, h4, [role="heading"], .pymv4e'))
    if not name_el:
        return None
    name = name_el.get_text(strip=True)
    if not name:
        return None

    # Price
    price = 0
    price_el = (card.select_one('.a8Pemb, .HRLxBb, .kHxwFf, .XrAfOe') or
                card.select_one('[data-price], .sh-dgr__content .a8Pemb'))
    if price_el:
        price_text = price_el.get_text(strip=True)
        # Handle ₹ and comma formatting
        match = re.search(r'[\₹Rs\.]*\s*([\d,]+(?:\.\d+)?)', price_text)
        if match:
            price = float(match.group(1).replace(',', ''))
    
    if price <= 0:
        # Try any text with ₹
        for el in card.find_all(string=re.compile(r'[₹]')):
            m = re.search(r'₹\s*([\d,]+)', str(el))
            if m:
                price = float(m.group(1).replace(',', ''))
                break
    
    if price <= 0:
        return None

    # Retailer/Platform
    retailer_el = (card.select_one('.aULzUe, .IuHnof, .E5ocAb, .zPEcBd') or
                   card.select_one('.sh-dgr__content .aULzUe'))
    retailer = retailer_el.get_text(strip=True).lower() if retailer_el else ""
    
    platform_id = _identify_platform(retailer)
    platform_name = PLATFORM_NAMES.get(platform_id, retailer.title() if retailer else "Online Store")

    # Quantity from name
    qty_val, base_unit, display_qty = parse_quantity(name)
    price_per_unit = price / qty_val if qty_val > 0 else price

    # Image
    img_el = card.select_one('img')
    img_url = ""
    if img_el:
        img_url = img_el.get('src', '') or img_el.get('data-src', '')

    # Product link
    link_el = card.select_one('a[href*="url?"], a[href*="shopping"]')
    product_url = ""
    if link_el:
        href = link_el.get('href', '')
        if href.startswith('/'):
            product_url = f"https://www.google.com{href}"
        elif href.startswith('http'):
            product_url = href

    return PriceEntry(
        platform_id=platform_id or "other",
        platform_name=platform_name,
        product_name=name,
        price=price,
        mrp=None,
        quantity=qty_val,
        display_quantity=display_qty,
        unit=base_unit,
        price_per_unit=price_per_unit,
        in_stock=True,
        image_url=img_url,
        product_url=product_url,
        brand="",
    )


def _parse_structured_data(soup: BeautifulSoup, limit: int) -> list[PriceEntry]:
    """Try to parse structured product data from script tags."""
    entries = []
    scripts = soup.find_all("script", type="application/ld+json")
    for script in scripts:
        try:
            data = json.loads(script.string)
            if isinstance(data, list):
                for item in data:
                    entry = _parse_ld_json(item)
                    if entry:
                        entries.append(entry)
                        if len(entries) >= limit:
                            return entries
            elif isinstance(data, dict):
                entry = _parse_ld_json(data)
                if entry:
                    entries.append(entry)
        except Exception:
            continue
    return entries


def _parse_ld_json(item: dict) -> PriceEntry | None:
    """Parse a single structured data product."""
    try:
        if item.get("@type") not in ("Product", "Offer"):
            return None
        
        name = item.get("name", "")
        offers = item.get("offers", {})
        if isinstance(offers, list):
            offers = offers[0] if offers else {}
        
        price = float(offers.get("price", 0) or offers.get("lowPrice", 0))
        if price <= 0:
            return None
        
        seller = offers.get("seller", {}).get("name", "") if isinstance(offers.get("seller"), dict) else ""
        platform_id = _identify_platform(seller.lower())
        
        qty_val, base_unit, display_qty = parse_quantity(name)
        price_per_unit = price / qty_val if qty_val > 0 else price
        
        return PriceEntry(
            platform_id=platform_id or "other",
            platform_name=PLATFORM_NAMES.get(platform_id, seller or "Online"),
            product_name=name,
            price=price,
            mrp=None,
            quantity=qty_val,
            display_quantity=display_qty,
            unit=base_unit,
            price_per_unit=price_per_unit,
            in_stock=offers.get("availability", "") != "OutOfStock",
            image_url=item.get("image", ""),
            product_url=offers.get("url", ""),
            brand=item.get("brand", {}).get("name", "") if isinstance(item.get("brand"), dict) else "",
        )
    except Exception:
        return None


def _identify_platform(retailer: str) -> str:
    """Try to match a retailer name to a known platform ID."""
    retailer = retailer.lower().strip()
    for key, pid in RETAILER_MAP.items():
        if key in retailer:
            return pid
    return ""
