"""Amazon India (Fresh/Grocery) scraper — session-based approach."""
import httpx
import re
import logging
from bs4 import BeautifulSoup
from .base import PriceEntry, parse_quantity

logger = logging.getLogger(__name__)

SEARCH_URL = "https://www.amazon.in/s"
HOME_URL = "https://www.amazon.in"

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8",
    "Accept-Language": "en-IN,en-US;q=0.9,en;q=0.8",
    "Accept-Encoding": "gzip, deflate, br",
    "Cache-Control": "no-cache",
    "Connection": "keep-alive",
    "Sec-Fetch-Dest": "document",
    "Sec-Fetch-Mode": "navigate",
    "Sec-Fetch-Site": "same-origin",
    "Sec-Fetch-User": "?1",
    "Upgrade-Insecure-Requests": "1",
    "Sec-Ch-Ua": '"Chromium";v="122", "Not(A:Brand";v="24", "Google Chrome";v="122"',
    "Sec-Ch-Ua-Mobile": "?0",
    "Sec-Ch-Ua-Platform": '"macOS"',
}


async def scrape(query: str, limit: int = 8) -> list[PriceEntry]:
    """Scrape Amazon.in search results for grocery items."""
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
                pass

            # Step 2: Search with cookies
            params = {
                "k": f"{query} grocery",
                "ref": "nb_sb_noss",
            }
            resp = await client.get(SEARCH_URL, params=params)
            if resp.status_code != 200:
                logger.warning(f"Amazon search returned {resp.status_code}")
                return results

            html = resp.text
            soup = BeautifulSoup(html, "lxml")

            # Amazon search result cards
            cards = soup.select('[data-component-type="s-search-result"]')
            if not cards:
                cards = soup.select('.s-result-item[data-asin]')

            for card in cards[:limit]:
                try:
                    asin = card.get("data-asin", "")
                    if not asin or asin == "":
                        continue

                    # Skip sponsored/ad results if possible
                    if card.select_one('.s-label-popover-default'):
                        continue

                    # Product name
                    title_el = card.select_one('h2 a span, h2 span.a-text-normal')
                    if not title_el:
                        continue
                    name = title_el.get_text(strip=True)
                    if not name or len(name) < 3:
                        continue

                    # Price
                    price_whole = card.select_one('.a-price:not(.a-text-price) .a-price-whole')
                    if not price_whole:
                        continue
                    price_text = re.sub(r'[^\d]', '', price_whole.get_text(strip=True))
                    if not price_text:
                        continue
                    price = float(price_text)

                    # MRP
                    mrp = None
                    mrp_el = card.select_one('.a-price.a-text-price .a-offscreen')
                    if mrp_el:
                        mrp_text = re.sub(r'[^\d.]', '', mrp_el.get_text(strip=True))
                        if mrp_text:
                            mrp_val = float(mrp_text)
                            if mrp_val > price:
                                mrp = mrp_val

                    # Quantity from product name
                    qty_val, base_unit, display_qty = parse_quantity(name)
                    price_per_unit = price / qty_val if qty_val > 0 else price

                    # Image
                    img_el = card.select_one('img.s-image')
                    img_url = img_el.get('src', '') if img_el else ''

                    # Product URL
                    link_el = card.select_one('h2 a')
                    href = link_el.get('href', '') if link_el else ''
                    product_url = f"https://www.amazon.in{href}" if href.startswith('/') else href
                    if not product_url:
                        product_url = f"https://www.amazon.in/dp/{asin}"

                    results.append(PriceEntry(
                        platform_id="amazon",
                        platform_name="Amazon",
                        product_name=name,
                        price=price,
                        mrp=mrp,
                        quantity=qty_val,
                        display_quantity=display_qty,
                        unit=base_unit,
                        price_per_unit=price_per_unit,
                        in_stock=True,
                        image_url=img_url,
                        product_url=product_url,
                        brand="",
                    ))
                except Exception as e:
                    logger.warning(f"Amazon parse error for card: {e}")
                    continue

    except Exception as e:
        logger.error(f"Amazon scrape error: {e}")

    return results
