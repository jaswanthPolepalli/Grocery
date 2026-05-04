"""
Swiggy Instamart scraper — attempts internal API endpoints.
"""
import httpx
import re
import logging
from bs4 import BeautifulSoup
from .base import PriceEntry, parse_quantity

logger = logging.getLogger(__name__)

SEARCH_URL = "https://www.swiggy.com/api/instamart/search"
HTML_URL = "https://www.swiggy.com/instamart/search"

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
    "Accept": "application/json, text/html, */*",
    "Accept-Language": "en-US,en;q=0.9",
    "Referer": "https://www.swiggy.com/instamart",
    "Origin": "https://www.swiggy.com",
    "Content-Type": "application/json",
}


async def scrape(query: str, limit: int = 8) -> list[PriceEntry]:
    """Scrape Swiggy Instamart search results."""
    results = []
    try:
        async with httpx.AsyncClient(timeout=15, follow_redirects=True) as client:
            # Try the internal search API
            try:
                params = {"query": query}
                resp = await client.get(SEARCH_URL, params=params, headers=HEADERS)
                if resp.status_code == 200:
                    data = resp.json()
                    widgets = data.get("data", {}).get("widgets", []) or []
                    for widget in widgets:
                        products = widget.get("data", []) or []
                        for p in products[:limit]:
                            entry = _parse_api_product(p)
                            if entry:
                                results.append(entry)
                            if len(results) >= limit:
                                break
                        if results:
                            break
            except Exception as e:
                logger.debug(f"Swiggy API failed: {e}")

            # Fallback: HTML
            if not results:
                try:
                    resp = await client.get(
                        HTML_URL,
                        params={"query": query},
                        headers={**HEADERS, "Accept": "text/html,*/*", "Content-Type": "text/html"}
                    )
                    resp.raise_for_status()
                    soup = BeautifulSoup(resp.text, "lxml")
                    results = _parse_html(soup, limit)
                except Exception as e:
                    logger.debug(f"Swiggy HTML failed: {e}")

    except Exception as e:
        logger.error(f"Swiggy scrape error: {e}")

    return results


def _parse_api_product(p: dict) -> PriceEntry | None:
    try:
        variations = p.get("variations", [{}])
        var = variations[0] if variations else {}

        name = p.get("display_name", "") or p.get("name", "")
        if not name:
            return None

        price = float(var.get("price", 0) or p.get("price", 0) or
                      var.get("offer_price", 0))
        mrp = float(var.get("mrp", 0) or p.get("mrp", 0))
        if price <= 0:
            price = mrp
        if price <= 0:
            return None
        # Swiggy stores in paise sometimes
        if price > 10000:
            price /= 100
            mrp /= 100
        mrp_val = mrp if mrp > price else None

        quantity_str = var.get("quantity", "") or p.get("quantity", "")
        qty_val, base_unit, display_qty = parse_quantity(f"{name} {quantity_str}")
        if qty_val <= 0:
            qty_val = 1
            base_unit = "unit"
        price_per_unit = price / qty_val

        img = p.get("image", "") or p.get("images", [""])[0] if p.get("images") else ""
        brand = p.get("brand", "") or ""
        product_id = p.get("product_id", "") or p.get("id", "")
        product_url = f"https://www.swiggy.com/instamart/item/{product_id}" if product_id else ""
        in_stock = p.get("in_stock", True)

        return PriceEntry(
            platform_id="swiggy",
            platform_name="Swiggy Instamart",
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
    entries = []
    cards = soup.select('[class*="ProductCard"], [class*="product-card"], [data-testid*="product"]')

    for card in cards[:limit]:
        try:
            name_el = card.select_one('[class*="ProductName"], [class*="name"], h4')
            if not name_el:
                continue
            name = name_el.get_text(strip=True)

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
                platform_id="swiggy",
                platform_name="Swiggy Instamart",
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
