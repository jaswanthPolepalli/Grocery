"""
Zepto scraper — attempts their internal API and falls back to HTML.
"""
import httpx
import re
import logging
from bs4 import BeautifulSoup
from .base import PriceEntry, parse_quantity

logger = logging.getLogger(__name__)

SEARCH_URL = "https://www.zeptonow.com/search"
API_URL = "https://api.zeptonow.com/api/v3/search"

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
    "Accept": "application/json, text/html, */*",
    "Accept-Language": "en-US,en;q=0.9",
    "Referer": "https://www.zeptonow.com/",
    "Origin": "https://www.zeptonow.com",
}


async def scrape(query: str, limit: int = 8) -> list[PriceEntry]:
    """Scrape Zepto search results."""
    results = []
    try:
        async with httpx.AsyncClient(timeout=15, follow_redirects=True) as client:
            # Try internal API
            try:
                resp = await client.get(
                    API_URL,
                    params={"query": query, "pageNumber": 0, "mode": "SEARCH"},
                    headers=HEADERS
                )
                if resp.status_code == 200:
                    data = resp.json()
                    items = (data.get("data", {}).get("items", []) or
                            data.get("items", []) or
                            data.get("products", []) or [])
                    for item in items[:limit]:
                        entry = _parse_api_item(item)
                        if entry:
                            results.append(entry)
            except Exception as e:
                logger.debug(f"Zepto API failed: {e}")

            # Fallback: HTML
            if not results:
                try:
                    resp = await client.get(
                        SEARCH_URL,
                        params={"query": query},
                        headers={**HEADERS, "Accept": "text/html,*/*"}
                    )
                    resp.raise_for_status()
                    soup = BeautifulSoup(resp.text, "lxml")
                    results = _parse_html(soup, limit)
                except Exception as e:
                    logger.debug(f"Zepto HTML failed: {e}")

    except Exception as e:
        logger.error(f"Zepto scrape error: {e}")

    return results


def _parse_api_item(item: dict) -> PriceEntry | None:
    try:
        product = item.get("product", item)
        name = product.get("name", "") or product.get("title", "")
        if not name:
            return None

        price = float(product.get("sellingPrice", 0) or product.get("price", 0) or
                      product.get("offer_price", 0))
        mrp = float(product.get("mrp", 0) or product.get("maxRetailPrice", 0))
        if price <= 0:
            price = mrp
        if price <= 0:
            return None
        # Zepto often stores prices in paise
        if price > 10000:
            price /= 100
            mrp /= 100
        mrp_val = mrp if mrp > price else None

        unit_str = product.get("unitOfMeasure", "") or product.get("quantity", "")
        qty_val, base_unit, display_qty = parse_quantity(f"{name} {unit_str}")
        if qty_val <= 0:
            qty_val = 1
            base_unit = "unit"
        price_per_unit = price / qty_val

        img = (product.get("imageUrl", "") or product.get("image", "") or
               product.get("thumbnail", ""))
        brand = product.get("brand", "") or ""
        slug = product.get("slug", "") or ""
        product_url = f"https://www.zeptonow.com/pn/{slug}" if slug else ""

        return PriceEntry(
            platform_id="zepto",
            platform_name="Zepto",
            product_name=name,
            price=price,
            mrp=mrp_val,
            quantity=qty_val,
            display_quantity=display_qty,
            unit=base_unit,
            price_per_unit=price_per_unit,
            in_stock=True,
            image_url=img,
            product_url=product_url,
            brand=brand,
        )
    except Exception:
        return None


def _parse_html(soup: BeautifulSoup, limit: int) -> list[PriceEntry]:
    entries = []
    cards = soup.select('[data-testid*="product"], [class*="ProductCard"], [class*="product-card"]')

    for card in cards[:limit]:
        try:
            name_el = card.select_one('[class*="ProductName"], [class*="product-name"], h4, h5')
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
                platform_id="zepto",
                platform_name="Zepto",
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
