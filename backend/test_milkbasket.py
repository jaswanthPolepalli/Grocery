import asyncio
from playwright.async_api import async_playwright

async def test():
    async with async_playwright() as p:
        browser = await p.chromium.launch(headless=True, args=['--disable-blink-features=AutomationControlled'])
        ctx = await browser.new_context(
            user_agent='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            viewport={'width': 1280, 'height': 720},
            locale='en-IN',
        )
        page = await ctx.new_page()
        await page.add_init_script("Object.defineProperty(navigator, 'webdriver', { get: () => false });")

        # Test Milkbasket
        print('=== MILKBASKET ===')
        try:
            resp = await page.goto('https://www.milkbasket.com/search?query=basmati+rice', timeout=20000, wait_until='networkidle')
            print(f'Status: {resp.status}, URL: {page.url}')
            await page.wait_for_timeout(3000)
            content = await page.content()
            print(f'Content length: {len(content)}')
            data = await page.evaluate("""() => {
                const links = document.querySelectorAll('a[href*="/product"], a[href*="/p/"]');
                const prices = [];
                for (const el of document.querySelectorAll('*')) {
                    if (el.children.length > 0) continue;
                    const t = el.textContent?.trim() || '';
                    if (t.match(/^₹/) && t.length < 15) prices.push(t);
                }
                return {linkCount: links.length, priceCount: prices.length, prices: prices.slice(0,10), title: document.title};
            }""")
            print(f'Title: {data["title"]}')
            print(f'Product links: {data["linkCount"]}, Price elements: {data["priceCount"]}')
            if data['prices']:
                print(f'Sample prices: {data["prices"]}')
        except Exception as e:
            print(f'Error: {e}')

        # Test Country Delight (owns Milkbasket)
        print('\n=== COUNTRY DELIGHT ===')
        try:
            resp2 = await page.goto('https://www.countrydelight.in/', timeout=15000, wait_until='domcontentloaded')
            print(f'Status: {resp2.status}, URL: {page.url}')
            await page.wait_for_timeout(2000)
            print(f'Title: {await page.title()}')
        except Exception as e:
            print(f'Error: {e}')

        # Test milkbasket.com home
        print('\n=== MILKBASKET HOME ===')
        try:
            resp3 = await page.goto('https://www.milkbasket.com/', timeout=15000, wait_until='domcontentloaded')
            print(f'Status: {resp3.status}, URL: {page.url}')
            await page.wait_for_timeout(2000)
            content3 = await page.content()
            print(f'Content length: {len(content3)}, Title: {await page.title()}')
            # Check for categories or search functionality
            data3 = await page.evaluate("""() => {
                const allLinks = document.querySelectorAll('a');
                const catLinks = [];
                for (const a of allLinks) {
                    const href = a.href || '';
                    const text = a.textContent?.trim() || '';
                    if (text.length > 2 && text.length < 50) {
                        catLinks.push({href: href.substring(0, 80), text});
                    }
                }
                return catLinks.slice(0, 20);
            }""")
            for d in data3[:10]:
                print(f'  {d["text"]}: {d["href"]}')
        except Exception as e:
            print(f'Error: {e}')

        # Test milkbasket API directly
        print('\n=== MILKBASKET API ===')
        try:
            resp4 = await page.goto('https://api.milkbasket.com/v2/products/search?query=rice', timeout=15000)
            print(f'Status: {resp4.status}')
            body = await resp4.text()
            print(f'Body length: {len(body)}')
            print(body[:500])
        except Exception as e:
            print(f'Error: {e}')

        await browser.close()

asyncio.run(test())
