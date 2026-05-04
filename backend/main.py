"""
GrocerEase Price Comparison Backend v2 — Playwright Edition
FastAPI server using Playwright headless Chromium for real price scraping.
"""
import asyncio
import logging
import re
import time
from typing import Optional
from contextlib import asynccontextmanager
from urllib.parse import quote

from fastapi import FastAPI, Query
from fastapi.middleware.cors import CORSMiddleware
from playwright.async_api import async_playwright, Browser, BrowserContext

from scrapers.base import PriceEntry, parse_quantity

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger("grocerease")

# ── Shared browser ──────────────────────────────────────────
_browser: Optional[Browser] = None
_pw = None


async def get_browser() -> Browser:
    global _browser, _pw
    if _browser is None or not _browser.is_connected():
        _pw = await async_playwright().start()
        _browser = await _pw.chromium.launch(
            headless=True,
            args=['--disable-blink-features=AutomationControlled', '--no-sandbox', '--disable-dev-shm-usage'],
        )
        logger.info("Playwright browser launched")
    return _browser


async def new_context(pincode: str = "") -> BrowserContext:
    browser = await get_browser()
    cookies = []
    if pincode:
        # Set location cookies used by various platforms
        cookies = [
            # Flipkart pincode cookies
            {"name": "delivery_dest_pincode", "value": pincode, "domain": ".flipkart.com", "path": "/"},
            {"name": "dl_pincode", "value": pincode, "domain": ".flipkart.com", "path": "/"},
            # Amazon delivery pincode
            {"name": "session-id-apay", "value": pincode, "domain": ".amazon.in", "path": "/"},
        ]
    ctx = await browser.new_context(
        user_agent='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        viewport={'width': 1280, 'height': 720},
        locale='en-IN',
        extra_http_headers={'Accept-Language': 'en-IN,en;q=0.9'},
    )
    if cookies:
        await ctx.add_cookies(cookies)
    await ctx.add_init_script("Object.defineProperty(navigator, 'webdriver', { get: () => false });")
    return ctx


@asynccontextmanager
async def lifespan(_app):
    yield
    if _browser:
        await _browser.close()
    if _pw:
        await _pw.stop()
    logger.info("Browser closed")


# ── Brand extraction ────────────────────────────────────────
_BRANDS = [
    'India Gate', 'Daawat', 'Kohinoor', 'Fortune', 'Tata', 'Aashirvaad',
    'Patanjali', 'MTR', 'Everest', 'MDH', 'Catch', 'Saffola', 'Sunfeast',
    'Amul', 'Mother Dairy', 'Nestle', 'Britannia', 'Parle', 'Haldiram',
    'ITC', 'Laxmi', 'Pansari', 'Charminar', 'Lal Qilla',
    'Royal', 'BB Royal', 'Nature Fresh', 'Sri Sri', 'Organic Tattva',
    'Dawat', 'Best Value', 'Trust', '24 Mantra',
]


def _brand(name: str) -> str:
    nl = name.lower()
    for b in _BRANDS:
        if b.lower() in nl:
            return b
    return name.split()[0] if name else ''


# ── Scrapers ────────────────────────────────────────────────

async def scrape_amazon(query: str, limit: int, pincode: str = "") -> list[PriceEntry]:
    ctx = await new_context(pincode)
    try:
        page = await ctx.new_page()
        await page.goto(f"https://www.amazon.in/s?k={quote(query)}", timeout=25000, wait_until='domcontentloaded')
        await page.wait_for_timeout(2000)
        raw = await page.evaluate("""(limit) => {
            const out = [];
            for (const c of document.querySelectorAll('[data-component-type="s-search-result"]')) {
                if (out.length >= limit) break;
                const nm = c.querySelector('h2 span, h2 a span')?.textContent?.trim();
                const pw = c.querySelector('.a-price:not([data-a-strike]) .a-price-whole')?.textContent?.trim().replace(/[,.\\s]/g,'');
                const p = parseInt(pw); if (!nm || !p || isNaN(p)) continue;
                const mEl = c.querySelector('.a-price[data-a-strike] .a-offscreen');
                let mrp=null; if(mEl){mrp=parseFloat(mEl.textContent.replace(/[₹,\\s]/g,''))||null;}
                const img = c.querySelector('img.s-image')?.src||'';
                const asin = c.getAttribute('data-asin')||'';
                let hr = asin ? '/dp/'+asin : (c.querySelector('h2 a')?.getAttribute('href')||'');
                out.push({nm,p,mrp,img,hr});
            }
            return out;
        }""", limit)
        entries = []
        for r in raw:
            q2, u, d = parse_quantity(r['nm'])
            ppu = round(r['p']/q2, 4) if q2 else r['p']
            hr = ('https://www.amazon.in'+r['hr']) if r['hr'].startswith('/') else r['hr']
            entries.append(PriceEntry('amazon','Amazon',r['nm'][:120],r['p'],r.get('mrp'),q2,d,u,ppu,True,r['img'],hr,_brand(r['nm'])))
        logger.info(f"Amazon: {len(entries)} products")
        return entries
    except Exception as e:
        logger.error(f"Amazon: {e}")
        return []
    finally:
        await ctx.close()


async def scrape_flipkart(query: str, limit: int, pincode: str = "") -> list[PriceEntry]:
    ctx = await new_context(pincode)
    try:
        page = await ctx.new_page()
        await page.goto(f"https://www.flipkart.com/search?q={quote(query)}", timeout=25000, wait_until='domcontentloaded')
        await page.wait_for_timeout(2000)

        # Try to set delivery pincode via Flipkart's location input
        if pincode:
            try:
                # Look for pincode/delivery input and try to set it
                pin_input = page.locator('input[placeholder*="pincode"], input[placeholder*="Enter"], input[id*="pincodeInputId"]').first
                if await pin_input.is_visible(timeout=2000):
                    await pin_input.fill(pincode)
                    apply_btn = page.locator('button:has-text("Apply"), button:has-text("Check"), span:has-text("Check")').first
                    if await apply_btn.is_visible(timeout=1000):
                        await apply_btn.click()
                        await page.wait_for_timeout(2000)
            except Exception:
                pass  # Location setting is best-effort

        raw = await page.evaluate("""(limit) => {
            const out = [];
            for (const c of document.querySelectorAll('div[data-id]')) {
                if (out.length >= limit) break;
                const link = c.querySelector('a[href*="/p/"]');
                if (!link) continue;
                
                // Get individual price elements instead of regex on full text
                const allSpans = c.querySelectorAll('*');
                let price = 0, mrp = null;
                for (const sp of allSpans) {
                    if (sp.children.length > 0) continue;
                    const t = sp.textContent?.trim() || '';
                    const m = t.match(/^₹([\\d,]+)$/);
                    if (m) {
                        const val = parseInt(m[1].replace(/,/g, ''));
                        if (!price) { price = val; }
                        else if (!mrp && val > price) { mrp = val; }
                    }
                }
                if (!price) continue;
                
                // Get product name from card text before price
                const ft = c.textContent.trim();
                const priceIdx = ft.indexOf('₹');
                let nm = priceIdx > 0 ? ft.substring(0, priceIdx).trim() : '';
                // Remove trailing rating like "3.8(238)" or "5(1)"
                nm = nm.replace(/[\\d.]+\\([\\d,]+\\)\\s*$/, '').trim();
                // Remove "Bestseller" or "Hot Deal" badges
                nm = nm.replace(/^(Bestseller|Hot Deal|Sponsored)\\s*/i, '').trim();
                if (!nm || nm.length < 3) continue;
                
                const img = c.querySelector('img')?.src || '';
                let hr = link.getAttribute('href') || '';
                // Check for delivery availability text
                const cardText = c.textContent.toLowerCase();
                const notDeliverable = cardText.includes('not deliverable') || 
                                      cardText.includes('out of stock') ||
                                      cardText.includes('unavailable');
                out.push({nm, p: price, mrp, img, hr, notDeliverable});
            }
            return out;
        }""", limit)
        entries = []
        for r in raw:
            q2, u, d = parse_quantity(r['nm'])
            ppu = round(r['p']/q2, 4) if q2 else r['p']
            hr = ('https://www.flipkart.com'+r['hr']) if r['hr'].startswith('/') else r['hr']
            entries.append(PriceEntry('flipkart','Flipkart',r['nm'][:120],r['p'],r.get('mrp'),q2,d,u,ppu,not r.get('notDeliverable', False),r['img'],hr,_brand(r['nm'])))
        logger.info(f"Flipkart: {len(entries)} products")
        return entries
    except Exception as e:
        logger.error(f"Flipkart: {e}")
        return []
    finally:
        await ctx.close()


async def scrape_blinkit(query: str, limit: int, pincode: str = "") -> list[PriceEntry]:
    ctx = await new_context(pincode)
    try:
        page = await ctx.new_page()
        await page.goto(f"https://blinkit.com/s/?q={quote(query)}", timeout=25000, wait_until='networkidle')
        await page.wait_for_timeout(3000)
        raw = await page.evaluate("""(limit) => {
            const out=[], seen=new Set();
            for (const el of document.querySelectorAll('*')) {
                if(out.length>=limit) break;
                if(el.children.length>0) continue;
                const t=el.textContent?.trim()||'';
                if(!t.match(/^₹\\d/) || t.length>12) continue;
                let card=el;
                for(let i=0;i<6;i++){
                    if(!card.parentElement) break;
                    card=card.parentElement;
                    if(card.querySelector('img')&&card.textContent?.includes('ADD')&&card.textContent.length<500) break;
                }
                const ct=card.textContent?.trim();
                if(!ct||ct.length>500||seen.has(ct)) continue;
                seen.add(ct);
                const pm=ct.match(/₹(\\d+)/g);
                if(!pm) continue;
                const p=parseInt(pm[0].replace('₹',''));
                let mrp=pm.length>=2?parseInt(pm[1].replace('₹','')):null;
                const pi=ct.indexOf('₹');
                let nm=ct.substring(0,pi).replace(/^\\d+%\\s*OFF/i,'').replace(/^\\d+\\s*mins?/i,'').trim();
                // Remove trailing weight duplicates like "1 kg" at end if already in name
                nm = nm.replace(/(\\d+\\s*(?:kg|g|ml|l|pcs|pack))\\s*\\1$/i, '$1').trim();
                if(nm.length<3) continue;
                // Get product image (not delivery/eta icons)
                let img='';
                for(const im of card.querySelectorAll('img')){
                    const src=im.src||'';
                    if(src.includes('/app/images/products/') || src.includes('cdn-cgi/image') && src.includes('w=270')){img=src;break;}
                }
                if(!img){
                    // Try any large product image
                    for(const im of card.querySelectorAll('img')){
                        const src=im.src||'';
                        if(!src.includes('eta-icons') && !src.includes('assets/') && src.includes('grofers')){img=src;break;}
                    }
                }
                out.push({nm,p,mrp,img,hr: ''});
            }
            return out;
        }""", limit)
        entries = []
        for r in raw:
            # Clean product name: remove trailing weight duplicate
            nm = re.sub(r'(\d+(?:\.\d+)?\s*(?:kg|g|ml|l|pcs|pack))\s*$', '', r['nm'], flags=re.I).strip()
            if not nm:
                nm = r['nm']
            q2, u, d = parse_quantity(r['nm'])  # Use original for quantity parse
            ppu = round(r['p']/q2, 4) if q2 else r['p']
            # Blinkit SPA has no <a> links; construct search URL for the product name
            product_url = f"https://blinkit.com/s/?q={quote(nm[:80])}"
            entries.append(PriceEntry('blinkit','Blinkit',nm[:120],r['p'],r.get('mrp'),q2,d,u,ppu,True,r.get('img',''),product_url,_brand(nm)))
        logger.info(f"Blinkit: {len(entries)} products")
        return entries
    except Exception as e:
        logger.error(f"Blinkit: {e}")
        return []
    finally:
        await ctx.close()


async def scrape_swiggy(query: str, limit: int, pincode: str = "") -> list[PriceEntry]:
    ctx = await new_context(pincode)
    try:
        page = await ctx.new_page()
        await page.goto(f"https://www.swiggy.com/instamart/search?custom_back=true&query={quote(query)}", timeout=25000, wait_until='networkidle')
        await page.wait_for_timeout(3000)
        raw = await page.evaluate("""(limit) => {
            const out=[], seen=new Set();
            for (const el of document.querySelectorAll('*')) {
                if(out.length>=limit) break;
                if(el.children.length>0) continue;
                const t=el.textContent?.trim()||'';
                if(!t.match(/^₹\\d/) || t.length>12) continue;
                let card=el;
                for(let i=0;i<6;i++){if(!card.parentElement) break;card=card.parentElement;if(card.querySelector('img')&&card.textContent.length<400) break;}
                const ct=card.textContent?.trim();
                if(!ct||seen.has(ct)) continue; seen.add(ct);
                const pm=ct.match(/₹(\\d+)/g); if(!pm) continue;
                const p=parseInt(pm[0].replace('₹',''));
                let mrp=pm.length>=2?parseInt(pm[1].replace('₹','')):null;
                const pi=ct.indexOf('₹');
                let nm=ct.substring(0,pi).replace(/^\\d+%\\s*OFF/i,'').replace(/^\\d+\\s*mins?/i,'').trim();
                if(nm.length<3) continue;
                const img=card.querySelector('img')?.src||'';
                const hr=card.querySelector('a')?.href||'';
                out.push({nm,p,mrp,img,hr});
            }
            return out;
        }""", limit)
        entries = []
        for r in raw:
            q2, u, d = parse_quantity(r['nm'])
            ppu = round(r['p']/q2, 4) if q2 else r['p']
            product_url = r.get('hr','') or f"https://www.swiggy.com/instamart/search?query={quote(r['nm'][:80])}"
            entries.append(PriceEntry('swiggy','Swiggy Instamart',r['nm'][:120],r['p'],r.get('mrp'),q2,d,u,ppu,True,r.get('img',''),product_url,_brand(r['nm'])))
        logger.info(f"Swiggy: {len(entries)} products")
        return entries
    except Exception as e:
        logger.error(f"Swiggy: {e}")
        return []
    finally:
        await ctx.close()


async def scrape_zepto(query: str, limit: int, pincode: str = "") -> list[PriceEntry]:
    ctx = await new_context(pincode)
    try:
        page = await ctx.new_page()
        await page.goto(f"https://www.zepto.com/search?query={quote(query)}", timeout=25000, wait_until='networkidle')
        await page.wait_for_timeout(3000)
        raw = await page.evaluate("""(limit) => {
            const out = [];
            // Zepto uses product links with specific patterns
            const links = document.querySelectorAll('a[href*="/product/"], a[href*="/pn/"]');
            const seen = new Set();
            for (const link of links) {
                if (out.length >= limit) break;
                const href = link.href || '';
                if (seen.has(href)) continue;
                seen.add(href);
                
                // Get the card (link itself or its parent)
                const card = link;
                const ct = card.textContent?.trim() || '';
                if (ct.length < 5 || ct.length > 500) continue;
                
                const pm = ct.match(/₹(\\d+)/g);
                if (!pm) continue;
                const p = parseInt(pm[0].replace('₹', ''));
                let mrp = pm.length >= 2 ? parseInt(pm[1].replace('₹', '')) : null;
                
                // Name: text before first ₹, cleaned
                const pi = ct.indexOf('₹');
                let nm = ct.substring(0, pi)
                    .replace(/^\\d+%\\s*OFF/i, '')
                    .replace(/^\\d+\\s*mins?/i, '')
                    .replace(/ADD$/i, '')
                    .trim();
                if (nm.length < 5) continue;
                
                const img = card.querySelector('img')?.src || '';
                out.push({nm, p, mrp, img, hr: href});
            }
            
            // Fallback: generic price-element walk if no links found
            if (out.length === 0) {
                const seen2 = new Set();
                for (const el of document.querySelectorAll('*')) {
                    if (out.length >= limit) break;
                    if (el.children.length > 0) continue;
                    const t = el.textContent?.trim() || '';
                    if (!t.match(/^₹\\d/) || t.length > 12) continue;
                    let card = el;
                    for (let i = 0; i < 8; i++) {
                        if (!card.parentElement) break;
                        card = card.parentElement;
                        if (card.querySelector('img') && card.textContent.length > 20 && card.textContent.length < 500) break;
                    }
                    const ct = card.textContent?.trim();
                    if (!ct || seen2.has(ct) || ct.length < 20) continue;
                    seen2.add(ct);
                    const pm = ct.match(/₹(\\d+)/g);
                    if (!pm) continue;
                    const p = parseInt(pm[0].replace('₹', ''));
                    let mrp = pm.length >= 2 ? parseInt(pm[1].replace('₹', '')) : null;
                    const pi = ct.indexOf('₹');
                    let nm = ct.substring(0, pi).replace(/^\\d+%\\s*OFF/i, '').replace(/^\\d+\\s*mins?/i, '').replace(/ADD$/i, '').trim();
                    if (nm.length < 5) continue;
                    const img = card.querySelector('img')?.src || '';
                    out.push({nm, p, mrp, img, hr: ''});
                }
            }
            return out;
        }""", limit)
        entries = []
        for r in raw:
            q2, u, d = parse_quantity(r['nm'])
            ppu = round(r['p']/q2, 4) if q2 else r['p']
            product_url = r.get('hr','') or f"https://www.zepto.com/search?query={quote(r['nm'][:80])}"
            entries.append(PriceEntry('zepto','Zepto',r['nm'][:120],r['p'],r.get('mrp'),q2,d,u,ppu,True,r.get('img',''),product_url,_brand(r['nm'])))
        logger.info(f"Zepto: {len(entries)} products")
        return entries
    except Exception as e:
        logger.error(f"Zepto: {e}")
        return []
    finally:
        await ctx.close()


# ── Milkbasket ──────────────────────────────────────────────
async def scrape_milkbasket(query: str, limit: int = 5, pincode: str = "") -> list[PriceEntry]:
    browser = await get_browser()
    ctx = await browser.new_context(
        user_agent="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36",
        viewport={"width": 1280, "height": 800},
    )
    try:
        page = await ctx.new_page()
        url = f"https://www.milkbasket.com/search/{quote(query)}"
        await page.goto(url, wait_until="domcontentloaded", timeout=20000)
        # Wait for product images to appear, or fall back to timeout
        try:
            await page.wait_for_selector('img[src*="/products/"]', timeout=8000)
        except Exception:
            pass
        await page.wait_for_timeout(1000)

        raw = await page.evaluate("""(limit) => {
            const out = [];
            // Find all product images (from milkbasket product CDN, not banners)
            const imgs = document.querySelectorAll('img[src*="/products/"]');
            const seen = new Set();
            for (const img of imgs) {
                if (out.length >= limit) break;
                // Walk up to find the product card container
                let card = img;
                for (let i = 0; i < 8; i++) {
                    if (!card.parentElement) break;
                    card = card.parentElement;
                    // Stop when we find a container with price text
                    if (card.textContent && card.textContent.includes('₹')) break;
                }
                const ct = card.textContent?.trim();
                if (!ct || seen.has(ct) || ct.length < 10) continue;
                seen.add(ct);
                // Extract prices from leaf elements (more accurate than regex on full text)
                const leafPrices = [];
                card.querySelectorAll('*').forEach(el => {
                    if (el.children.length === 0 && el.textContent.includes('₹')) {
                        const m = el.textContent.trim().match(/₹([\d.]+)/);
                        if (m) leafPrices.push(parseFloat(m[1]));
                    }
                });
                if (leafPrices.length === 0) continue;
                // First leaf price = selling price, second = MRP
                const price = leafPrices[0];
                let mrp = leafPrices.length >= 2 ? leafPrices[1] : null;
                if (mrp !== null && mrp <= price) mrp = null;
                // Extract name: text before first ₹
                const pi = ct.indexOf('₹');
                let nm = ct.substring(0, pi).trim();
                if (nm.length < 3) continue;
                const imgSrc = img.src || '';
                // Find link
                const link = card.querySelector('a[href]');
                const href = link ? link.href : '';
                out.push({nm, p: price, mrp, img: imgSrc, hr: href});
            }
            return out;
        }""", limit)

        import re
        entries = []
        for r in raw:
            nm = r['nm']
            # Clean name: strip leading "XX%OFF" or "XX.X%OFF"
            nm = re.sub(r'^\d+(\.\d+)?%\s*OFF', '', nm, flags=re.IGNORECASE).strip()
            # Strip trailing weight like "1 KG", "500 GM", "1 L", "200 ML" etc.
            nm_clean = re.sub(r'\s*\d+(\.\d+)?\s*(KG|GM|G|ML|L|LTR|LITRE|LITER|PCS|PACK|UNIT)\s*$', '', nm, flags=re.IGNORECASE).strip()
            if len(nm_clean) >= 5:
                display_name = nm_clean
            else:
                display_name = nm
            q2, u, d = parse_quantity(nm)
            ppu = round(r['p'] / q2, 4) if q2 else r['p']
            # Milkbasket SPA has no <a> links; construct search URL
            product_url = f"https://www.milkbasket.com/search/{quote(display_name[:80])}"
            entries.append(PriceEntry(
                'milkbasket', 'Milkbasket', display_name[:120],
                r['p'], r.get('mrp'), q2, d, u, ppu, True,
                r.get('img', ''), product_url, _brand(nm)
            ))
        logger.info(f"Milkbasket: {len(entries)} products")
        return entries
    except Exception as e:
        logger.error(f"Milkbasket: {e}")
        return []
    finally:
        await ctx.close()


# ── Shopsy ──────────────────────────────────────────────────
async def scrape_shopsy(query: str, limit: int = 5, pincode: str = "") -> list[PriceEntry]:
    ctx = await new_context(pincode)
    try:
        page = await ctx.new_page()
        await page.goto(f"https://www.shopsy.in/search?q={quote(query)}", timeout=25000, wait_until='domcontentloaded')
        await page.wait_for_timeout(5000)
        # Scroll to trigger lazy-load
        await page.evaluate("window.scrollTo(0, 500)")
        await page.wait_for_timeout(2000)

        raw = await page.evaluate("""(limit) => {
            const out = [], seen = new Set();
            for (const img of document.querySelectorAll('img')) {
                if (out.length >= limit) break;
                const src = img.src || '';
                if (!src.includes('rukminim') || src.includes('promos') || src.includes('/www/')) continue;
                let card = img;
                for (let i = 0; i < 8; i++) {
                    if (!card.parentElement) break;
                    card = card.parentElement;
                    const ct = card.textContent || '';
                    if (ct.includes('\u20b9') && ct.length > 20 && ct.length < 600) break;
                }
                const ct = card.textContent?.trim() || '';
                if (ct.length < 20 || ct.length > 600 || !ct.includes('\u20b9') || seen.has(ct)) continue;
                seen.add(ct);
                // Extract leaf text nodes
                const leaves = [];
                for (const el of card.querySelectorAll('*')) {
                    if (el.children.length > 0) continue;
                    const t = el.textContent?.trim();
                    if (t) leaves.push(t);
                }
                if (leaves.length < 3) continue;
                // Pattern: [name, "XX% off", MRP, "₹price", ...]
                const nm = leaves[0] || '';
                let price = 0, mrp = null;
                for (const lf of leaves) {
                    const pm = lf.match(/^\u20b9([\d,]+)$/);
                    if (pm) { price = parseInt(pm[1].replace(/,/g, '')); break; }
                }
                for (const lf of leaves) {
                    const v = parseInt(lf.replace(/,/g, ''));
                    if (!isNaN(v) && v > price && lf.match(/^[\d,]+$/)) { mrp = v; break; }
                }
                if (!nm || !price || nm.length < 3) continue;
                out.push({nm: nm, p: price, mrp: mrp, img: src});
            }
            return out;
        }""", limit)

        entries = []
        for r in raw:
            nm = r['nm']
            q2, u, d = parse_quantity(nm)
            ppu = round(r['p'] / q2, 4) if q2 else r['p']
            product_url = f"https://www.shopsy.in/search?q={quote(nm[:80])}"
            entries.append(PriceEntry(
                'shopsy', 'Shopsy', nm[:120],
                r['p'], r.get('mrp'), q2, d, u, ppu, True,
                r.get('img', ''), product_url, _brand(nm)
            ))
        logger.info(f"Shopsy: {len(entries)} products")
        return entries
    except Exception as e:
        logger.error(f"Shopsy: {e}")
        return []
    finally:
        await ctx.close()


# ── Scraper registry ────────────────────────────────────────
SCRAPERS = {
    "amazon": ("Amazon", scrape_amazon),
    "flipkart": ("Flipkart", scrape_flipkart),
    "blinkit": ("Blinkit", scrape_blinkit),
    "swiggy": ("Swiggy Instamart", scrape_swiggy),
    "zepto": ("Zepto", scrape_zepto),
    "milkbasket": ("Milkbasket", scrape_milkbasket),
    "shopsy": ("Shopsy", scrape_shopsy),
}

# ── FastAPI app ─────────────────────────────────────────────
app = FastAPI(title="GrocerEase Price API", version="2.0.0", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"])

_cache: dict[str, tuple[float, list[dict], dict]] = {}
CACHE_TTL = 300


@app.get("/")
async def root():
    return {"service": "GrocerEase Price API", "version": "2.0.0", "engine": "Playwright"}


@app.get("/health")
async def health():
    return {"status": "ok", "browser": _browser is not None and _browser.is_connected() if _browser else False}


@app.get("/platforms")
async def platforms():
    return {"platforms": [{"id": k, "name": v[0]} for k, v in SCRAPERS.items()]}


@app.get("/prices")
async def get_prices(
    query: str = Query(..., min_length=1),
    platforms: Optional[str] = Query(None),
    limit: int = Query(5, ge=1, le=20),
    pincode: Optional[str] = Query(None, description="User pincode for location-aware scraping"),
):
    pc = pincode or ""
    ck = f"{query.lower().strip()}|{platforms or 'all'}|{limit}|{pc}"
    if ck in _cache:
        ts, cr, cs = _cache[ck]
        if time.time() - ts < CACHE_TTL:
            return {"query": query, "total_results": len(cr), "results": cr, "platform_status": cs, "from_cache": True}

    pids = [p.strip() for p in platforms.split(",")] if platforms else list(SCRAPERS.keys())
    tasks, active = [], []
    for pid in pids:
        if pid in SCRAPERS:
            tasks.append(_safe_scrape(pid, SCRAPERS[pid][1], query, limit, pc))
            active.append(pid)

    logger.info(f"Scraping {len(tasks)} platforms for '{query}'…")
    t0 = time.time()
    results = await asyncio.gather(*tasks)
    elapsed = time.time() - t0

    flat, pstat = [], {}
    for pid, entries in zip(active, results):
        nm = SCRAPERS[pid][0]
        if entries:
            pstat[pid] = {"name": nm, "status": "ok", "count": len(entries)}
            flat.extend(e.to_dict() for e in entries)
        else:
            pstat[pid] = {"name": nm, "status": "no_results", "count": 0, "search_url": _search_url(pid, query)}

    flat.sort(key=lambda x: (0 if x["in_stock"] else 1, x["price_per_unit"]))
    _cache[ck] = (time.time(), flat, pstat)
    return {"query": query, "total_results": len(flat), "results": flat, "platform_status": pstat, "elapsed_seconds": round(elapsed, 2), "from_cache": False}


async def _safe_scrape(pid, fn, q, lim, pincode=""):
    try:
        return await asyncio.wait_for(fn(q, lim, pincode=pincode), timeout=35)
    except asyncio.TimeoutError:
        logger.warning(f"{pid}: timeout"); return []
    except Exception as e:
        logger.error(f"{pid}: {e}"); return []


def _search_url(pid, q):
    qe = quote(q)
    return {
        "amazon": f"https://www.amazon.in/s?k={qe}",
        "flipkart": f"https://www.flipkart.com/search?q={qe}",
        "blinkit": f"https://blinkit.com/s/?q={qe}",
        "swiggy": f"https://www.swiggy.com/instamart/search?query={qe}",
        "zepto": f"https://www.zepto.com/search?query={qe}",
        "milkbasket": f"https://www.milkbasket.com/search/{qe}",
        "shopsy": f"https://www.shopsy.in/search?q={qe}",
        "bigbasket": f"https://www.bigbasket.com/ps/?q={qe}",
        "jiomart": f"https://www.jiomart.com/search/{qe}",
    }.get(pid, "")


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8001, log_level="info")
