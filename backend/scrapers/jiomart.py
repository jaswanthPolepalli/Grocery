"""JioMart scraper — uses their search API."""
import httpx
import logging
from .base import PriceEntry, parse_quantity

logger = logging.getLogger(__name__)

SEARCH_URL = "https://www.jiomart.com/catalogsearch/result/"
API_URL = "https://www.jiomart.com/api/product/search"

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
    "Accept": "application/json, text/html, */*",
    "Accept-Language": "en-US,en;q=0.9",
    "Referer": "https://www.jiomart.com/",
}


async def scrape(query: str, limit: int = 8) -> list[PriceEntry]:
    """Scrape JioMart search results."""
    results = []
    try:
        async with httpx.AsyncClient(timeout=15, follow_redirects=True) as client:
            # Try the JSON search API first
            resp = None
            data = None

            try:
                api_params = {"query": query, "page": 1, "size": limit}
                resp = await client.get(API_URL, params=api_params, headers=HEADERS)
                resp.raise_for_status()
                data = resp.json()
            except Exception:
                # Fallback: try HTML scraping
                pass

            if data:
                products = data.get("data", {}).get("products", []) or data.get("products", [])
            else:
                # HTML fallback - scrape search page
                try:
                    from bs4 import BeautifulSoup
                    html_resp = await client.get(
                        SEARCH_URL,
                        params={"q": query},
                        headers=HEADERS
                    )
                    html_resp.raise_for_status()
                    soup = BeautifulSoup(html_resp.text, "lxml")
                    products = _parse_html(soup)
                except Exception as e:
                    logger.warning(f"JioMart HTML fallback failed: {e}")
                    products = []

            for p in products[:limit]:
                try:
                    if isinstance(p, PriceEntry):
                        results.append(p)
                        continue

                    name = p.get("name", "") or p.get("product_name", "")
                    brand = p.get("brand", "") or p.get("brand_name", "") or ""

                    # Price
                    price = float(p.get("final_price", 0) or p.get("special_price", 0) or p.get("price", 0))
                    mrp = float(p.get("price", 0) or p.get("mrp", 0) or 0)
                    if price <= 0:
                        price = mrp
                    if price <= 0:
                        continue
                    mrp_val = mrp if mrp > price else None

                    # Quantity
                    size = p.get("size", "") or p.get("weight", "") or ""
                    qty_val, base_unit, display_qty = parse_quantity(f"{name} {size}")
                    if qty_val <= 0:
                        qty_val = 1
                        base_unit = "unit"
                    price_per_unit = price / qty_val

                    # Image
                    img = p.get("image", "") or p.get("product_image", "") or ""
                    if img and not img.startswith("http"):
                        img = f"https://www.jiomart.com{img}"

                    # Stock
                    in_stock = p.get("is_in_stock", True) or p.get("availability", True)

                    # URL
                    url_key = p.get("url_key", "") or p.get("slug", "")
                    product_url = f"https://www.jiomart.com/{url_key}" if url_key else f"https://www.jiomart.com/search/{query}"

                    results.append(PriceEntry(
                        platform_id="jiomart",
                        platform_name="JioMart",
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
                    ))
                except Exception as e:
                    logger.warning(f"JioMart parse error: {e}")
                    continue

    except Exception as e:
        logger.error(f"JioMart scrape error: {e}")

    return results


def _parse_html(soup) -> list[PriceEntry]:
    """Fallback: parse JioMart search HTML."""
    entries = []
    try:
        cards = soup.select('[data-product-id], .product-item, .plp-card-details-name')
        for card in cards[:8]:
            try:
                name_el = card.select_one('.plp-card-details-name, .product-name, h3')
                price_el = card.select_one('.plp-card-details-price span, .final-price, .special-price')
                mrp_el = card.select_one('.plp-card-details-mrp, .old-price')
                
                if not name_el or not price_el:
                    continue
                
                import re
                name = name_el.get_text(strip=True)
                price_text = re.sub(r'[^\d.]', '', price_el.get_text(strip=True))
                price = float(price_text) if price_text else 0
                if price <= 0:
                    continue

                mrp = None
                if mrp_el:
                    mrp_text = re.sub(r'[^\d.]', '', mrp_el.get_text(strip=True))
                    mrp = float(mrp_text) if mrp_text else None

                qty_val, base_unit, display_qty = parse_quantity(name)
                price_per_unit = price / qty_val if qty_val > 0 else price

                img_el = card.select_one('img')
                img = img_el.get('src', '') or img_el.get('data-src', '') if img_el else ''

                entries.append(PriceEntry(
                    platform_id="jiomart",
                    platform_name="JioMart",
                    product_name=name,
                    price=price,
                    mrp=mrp,
                    quantity=qty_val,
                    display_quantity=display_qty,
                    unit=base_unit,
                    price_per_unit=price_per_unit,
                    in_stock=True,
                    image_url=img,
                    product_url="",
                    brand="",
                ))
            except Exception:
                continue
    except Exception:
        pass
    return entries
