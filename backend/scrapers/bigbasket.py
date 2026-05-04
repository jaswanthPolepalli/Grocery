"""BigBasket scraper — uses session-based approach with proper cookies."""
import httpx
import logging
from .base import PriceEntry, parse_quantity

logger = logging.getLogger(__name__)

# BigBasket public search page & API
HOME_URL = "https://www.bigbasket.com"
SEARCH_URL = "https://www.bigbasket.com/listing-svc/v2/products"
SEARCH_PAGE = "https://www.bigbasket.com/ps/"

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8",
    "Accept-Language": "en-IN,en-US;q=0.9,en;q=0.8",
    "Accept-Encoding": "gzip, deflate, br",
    "Cache-Control": "no-cache",
    "Connection": "keep-alive",
    "Sec-Fetch-Dest": "document",
    "Sec-Fetch-Mode": "navigate",
    "Sec-Fetch-Site": "none",
    "Sec-Fetch-User": "?1",
    "Upgrade-Insecure-Requests": "1",
}


async def scrape(query: str, limit: int = 8) -> list[PriceEntry]:
    """Scrape BigBasket search results using session-based approach."""
    results = []
    try:
        async with httpx.AsyncClient(
            timeout=15,
            follow_redirects=True,
            headers=HEADERS,
        ) as client:
            # Step 1: Visit homepage to get session cookies
            try:
                await client.get(HOME_URL)
            except Exception:
                pass  # Continue even if this fails

            # Step 2: Try the listing-svc API with cookies from session
            try:
                api_headers = {
                    **HEADERS,
                    "Accept": "application/json, text/plain, */*",
                    "Referer": f"https://www.bigbasket.com/ps/?q={query}",
                    "X-Requested-With": "XMLHttpRequest",
                    "Sec-Fetch-Dest": "empty",
                    "Sec-Fetch-Mode": "cors",
                    "Sec-Fetch-Site": "same-origin",
                }
                resp = await client.get(
                    SEARCH_URL,
                    params={"type": "search", "slug": query, "page": 1, "size": limit},
                    headers=api_headers,
                )
                if resp.status_code == 200:
                    data = resp.json()
                    results = _parse_api_response(data, limit)
                    if results:
                        return results
            except Exception as e:
                logger.debug(f"BigBasket API attempt failed: {e}")

            # Step 3: Fallback - scrape the HTML search page
            try:
                from bs4 import BeautifulSoup
                resp = await client.get(SEARCH_PAGE, params={"q": query})
                if resp.status_code == 200:
                    soup = BeautifulSoup(resp.text, "lxml")
                    results = _parse_html(soup, query, limit)
            except Exception as e:
                logger.debug(f"BigBasket HTML fallback failed: {e}")

    except Exception as e:
        logger.error(f"BigBasket scrape error: {e}")

    return results


def _parse_api_response(data: dict, limit: int) -> list[PriceEntry]:
    """Parse BigBasket listing-svc JSON response."""
    results = []
    tabs = data.get("tabs", [])
    products = []
    for tab in tabs:
        for product_info in tab.get("product_info", {}).get("products", []):
            products.append(product_info)
    if not products:
        products = data.get("products", [])

    for p in products[:limit]:
        try:
            name = p.get("desc", "") or p.get("product_name", "") or p.get("p_desc", "")
            brand = p.get("brand", {}).get("name", "") if isinstance(p.get("brand"), dict) else str(p.get("brand", ""))

            pricing = p.get("pricing", {})
            sp = pricing.get("discount", {}).get("prim_val", {}).get("sp", 0)
            mrp = pricing.get("discount", {}).get("prim_val", {}).get("mrp", 0)
            if not sp:
                sp = pricing.get("prim_val", {}).get("sp", 0) or p.get("sp", 0)
            if not mrp:
                mrp = pricing.get("prim_val", {}).get("mrp", 0) or p.get("mrp", 0)

            price = float(sp) if sp else float(mrp) if mrp else 0
            mrp_val = float(mrp) if mrp and float(mrp) > price else None

            if price <= 0:
                continue

            w = p.get("w", "") or p.get("weight", "") or ""
            qty_val, base_unit, display_qty = parse_quantity(f"{name} {w}")
            if qty_val <= 0:
                qty_val = 1
                base_unit = "unit"
            price_per_unit = price / qty_val

            images = p.get("images", [])
            img_url = ""
            if images and isinstance(images, list):
                img_obj = images[0] if images else {}
                if isinstance(img_obj, dict):
                    img_url = img_obj.get("s", "") or img_obj.get("m", "") or img_obj.get("l", "")
                elif isinstance(img_obj, str):
                    img_url = img_obj

            in_stock = True
            avail = p.get("availability", {})
            if isinstance(avail, dict):
                in_stock = avail.get("avail_status", True)

            slug = p.get("absolute_url", "") or p.get("url", "")
            product_url = f"https://www.bigbasket.com{slug}" if slug.startswith("/") else slug or f"https://www.bigbasket.com/ps/?q={name}"

            results.append(PriceEntry(
                platform_id="bigbasket",
                platform_name="BigBasket",
                product_name=name,
                price=price,
                mrp=mrp_val,
                quantity=qty_val,
                display_quantity=display_qty,
                unit=base_unit,
                price_per_unit=price_per_unit,
                in_stock=in_stock,
                image_url=img_url,
                product_url=product_url,
                brand=brand,
            ))
        except Exception as e:
            logger.warning(f"BigBasket parse error: {e}")
            continue

    return results


def _parse_html(soup, query: str, limit: int) -> list[PriceEntry]:
    """Fallback: parse BigBasket search HTML."""
    import re
    entries = []

    # Look for JSON data embedded in the page (Next.js __NEXT_DATA__)
    scripts = soup.find_all("script", id="__NEXT_DATA__")
    if scripts:
        import json
        try:
            data = json.loads(scripts[0].string)
            page_props = data.get("props", {}).get("pageProps", {})
            products = page_props.get("products", []) or page_props.get("productList", [])
            if products:
                return _parse_api_response({"products": products}, limit)
        except Exception:
            pass

    # Traditional HTML parsing
    cards = soup.select(
        '.SKUDeck, [qa="product"], .product-card, '
        '[data-qa="product-item"], li[product-id]'
    )
    
    for card in cards[:limit]:
        try:
            name_el = card.select_one(
                '.SKUDeck__SKUName, [qa="product-name"], .product-name, h3, '
                '.DeckContentSection__DeckContentSectionName'
            )
            price_el = card.select_one(
                '.SKUDeck__SKUPrice, [qa="product-price"], .sp, .discnt-price, '
                '.Pricing__discountPrice, .Pricing___StyledLabel2'
            )
            if not name_el or not price_el:
                continue

            name = name_el.get_text(strip=True)
            price_text = re.sub(r'[^\d.]', '', price_el.get_text(strip=True))
            price = float(price_text) if price_text else 0
            if price <= 0:
                continue

            mrp = None
            mrp_el = card.select_one(
                '.SKUDeck__SKUMRP, .mrp, .Pricing__MRPPrice, .line-through'
            )
            if mrp_el:
                mrp_text = re.sub(r'[^\d.]', '', mrp_el.get_text(strip=True))
                if mrp_text:
                    mrp = float(mrp_text) if float(mrp_text) > price else None

            qty_val, base_unit, display_qty = parse_quantity(name)
            price_per_unit = price / qty_val if qty_val > 0 else price

            img_el = card.select_one('img')
            img = img_el.get('src', '') or img_el.get('data-src', '') if img_el else ''

            entries.append(PriceEntry(
                platform_id="bigbasket",
                platform_name="BigBasket",
                product_name=name,
                price=price,
                mrp=mrp,
                quantity=qty_val,
                display_quantity=display_qty,
                unit=base_unit,
                price_per_unit=price_per_unit,
                in_stock=True,
                image_url=img,
                product_url=f"https://www.bigbasket.com/ps/?q={query}",
                brand="",
            ))
        except Exception:
            continue

    return entries
