"""Flipkart Grocery scraper — scrapes search results HTML."""
import httpx
import re
import logging
from bs4 import BeautifulSoup
from .base import PriceEntry, parse_quantity

logger = logging.getLogger(__name__)

SEARCH_URL = "https://www.flipkart.com/search"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    "Accept-Language": "en-IN,en-US;q=0.9,en;q=0.8",
}


async def scrape(query: str, limit: int = 8) -> list[PriceEntry]:
    """Scrape Flipkart grocery search results."""
    results = []
    try:
        params = {
            "q": query,
            "marketplace": "GROCERY",
        }
        async with httpx.AsyncClient(timeout=15, follow_redirects=True) as client:
            resp = await client.get(SEARCH_URL, params=params, headers=HEADERS)
            resp.raise_for_status()
            html = resp.text

        soup = BeautifulSoup(html, "lxml")

        # Flipkart product cards — their class names are obfuscated, so use structural patterns
        # Look for product containers with price info
        cards = soup.select('[data-id], ._1AtVbE, .cPHDOP, ._75nlfW')
        if not cards:
            # Try broader selector
            cards = soup.select('div[data-id]')

        # Also try the newer Flipkart layout
        if not cards:
            cards = _find_product_cards(soup)

        for card in cards[:limit]:
            try:
                # Product name
                name_el = (card.select_one('a[title], .IRpwTa, ._4rR01T, .KzDlHZ, .wjcEIp') or
                          card.select_one('a[href*="/p/"]'))
                if not name_el:
                    continue
                name = name_el.get('title', '') or name_el.get_text(strip=True)
                if not name or len(name) < 3:
                    continue

                # Price
                price = 0
                price_els = card.select('._30jeq3, ._25b18c, .Nx9bqj')
                for pel in price_els:
                    price_text = re.sub(r'[^\d.]', '', pel.get_text(strip=True))
                    if price_text:
                        price = float(price_text)
                        break
                if price <= 0:
                    # Try any element containing ₹
                    for el in card.find_all(string=re.compile(r'₹')):
                        m = re.search(r'₹\s*([\d,]+)', el)
                        if m:
                            price = float(m.group(1).replace(',', ''))
                            break
                if price <= 0:
                    continue

                # MRP
                mrp = None
                mrp_els = card.select('._3I9_wc, ._2p2XS2, .yRaY8j')
                for mel in mrp_els:
                    mrp_text = re.sub(r'[^\d.]', '', mel.get_text(strip=True))
                    if mrp_text:
                        mrp_val = float(mrp_text)
                        if mrp_val > price:
                            mrp = mrp_val
                        break

                # Quantity from name
                qty_val, base_unit, display_qty = parse_quantity(name)
                price_per_unit = price / qty_val if qty_val > 0 else price

                # Image
                img_el = card.select_one('img[src*="rukminim"], img._396cs4, img.DByuf4')
                if not img_el:
                    img_el = card.select_one('img')
                img_url = (img_el.get('src', '') or img_el.get('data-src', '')) if img_el else ''

                # Product URL
                link_el = card.select_one('a[href*="/p/"], a[href*="/product/"]')
                if not link_el:
                    link_el = card.select_one('a[href]')
                href = link_el.get('href', '') if link_el else ''
                product_url = f"https://www.flipkart.com{href}" if href.startswith('/') else href

                results.append(PriceEntry(
                    platform_id="flipkart",
                    platform_name="Flipkart Grocery",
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
                logger.warning(f"Flipkart parse error: {e}")
                continue

    except httpx.HTTPStatusError as e:
        logger.error(f"Flipkart HTTP error: {e.response.status_code}")
    except Exception as e:
        logger.error(f"Flipkart scrape error: {e}")

    return results


def _find_product_cards(soup):
    """Try to find product cards by looking for price patterns."""
    cards = []
    # Find all divs that contain ₹ price text
    for div in soup.find_all('div'):
        text = div.get_text()
        if '₹' in text and len(div.find_all('a')) >= 1:
            # Check it's not too large (whole page) or too small
            inner_html = str(div)
            if 200 < len(inner_html) < 5000:
                cards.append(div)
    return cards[:10]
