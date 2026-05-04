import asyncio
from playwright.async_api import async_playwright

async def test():
    async with async_playwright() as p:
        browser = await p.chromium.launch(headless=True, args=['--disable-blink-features=AutomationControlled'])
        ctx = await browser.new_context(
            user_agent='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            viewport={'width': 1280, 'height': 720}, locale='en-IN',
        )
        page = await ctx.new_page()
        await page.add_init_script("Object.defineProperty(navigator, 'webdriver', { get: () => false });")

        await page.goto('https://www.milkbasket.com/search/basmati%20rice', timeout=15000, wait_until='domcontentloaded')
        await page.wait_for_timeout(3000)

        data = await page.evaluate("""() => {
            const products = [];
            const seen = new Set();

            // Walk DOM for price elements (leaf ₹ nodes), then find parent card
            for (const el of document.querySelectorAll('*')) {
                if (products.length >= 10) break;
                if (el.children.length > 0) continue;
                const t = el.textContent?.trim() || '';
                if (!t.match(/^₹\\d/) || t.length > 12) continue;

                // Walk up to find a product card (parent with image + name)
                let card = el;
                for (let i = 0; i < 8; i++) {
                    if (!card.parentElement) break;
                    card = card.parentElement;
                    const hasImg = card.querySelector('img[src*="milkbasket"], img[src*="file."]') !== null;
                    const text = card.textContent?.trim() || '';
                    if (hasImg && text.length > 10 && text.length < 600) break;
                }

                const ct = card.textContent?.trim() || '';
                if (ct.length < 10 || ct.length > 600 || seen.has(ct)) continue;
                seen.add(ct);

                // Get details
                const imgs = card.querySelectorAll('img');
                let imgSrc = '';
                for (const img of imgs) {
                    const src = img.src || '';
                    if (src.includes('milkbasket') || src.includes('file.')) {
                        imgSrc = src;
                        break;
                    }
                }

                const allPrices = ct.match(/₹(\\d+)/g);
                if (!allPrices || allPrices.length === 0) continue;

                const price = parseInt(allPrices[0].replace('₹', ''));
                let mrp = allPrices.length >= 2 ? parseInt(allPrices[1].replace('₹', '')) : null;

                // Name is text before first ₹
                const pi = ct.indexOf('₹');
                let name = ct.substring(0, pi).trim();
                // Clean up
                name = name.replace(/^(Add|ADD|\\+|\\-)\\s*/i, '').trim();
                name = name.replace(/(Add|ADD|\\+|\\-)\\s*$/i, '').trim();

                const link = card.querySelector('a');
                const href = link?.href || '';

                if (name.length > 3 && price) {
                    products.push({
                        name,
                        price,
                        mrp,
                        image: imgSrc,
                        href,
                        cardText: ct.substring(0, 200),
                    });
                }
            }
            return products;
        }""")

        print(f"Found {len(data)} products:")
        for p in data:
            print(f"\n  Name: {p['name'][:80]}")
            print(f"  Price: ₹{p['price']}, MRP: {'₹'+str(p['mrp']) if p['mrp'] else '-'}")
            print(f"  Image: {p['image'][:80]}")
            print(f"  Link: {p['href'][:80]}")
            print(f"  Card: {p['cardText'][:120]}")

        await browser.close()

asyncio.run(test())
