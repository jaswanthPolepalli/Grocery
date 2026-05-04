import asyncio
from playwright.async_api import async_playwright
import httpx

async def test():
    # First try their API directly - no browser needed
    print('=== TRY MILKBASKET API (httpx) ===')
    async with httpx.AsyncClient(timeout=15, follow_redirects=True, headers={
        'User-Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)',
        'Accept': 'application/json',
    }) as client:
        for url in [
            'https://api.milkbasket.com/v2/products/search?query=rice',
            'https://www.milkbasket.com/api/products/search?query=rice',
            'https://www.milkbasket.com/api/v1/products?search=rice',
        ]:
            try:
                r = await client.get(url)
                print(f'{url}\n  Status: {r.status_code}, Length: {len(r.text)}, Body: {r.text[:200]}')
            except Exception as e:
                print(f'{url}\n  Error: {e}')

    # Now browser test with shorter timeout
    print('\n=== MILKBASKET (browser, domcontentloaded) ===')
    async with async_playwright() as p:
        browser = await p.chromium.launch(headless=True, args=['--disable-blink-features=AutomationControlled'])
        ctx = await browser.new_context(
            user_agent='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            viewport={'width': 1280, 'height': 720}, locale='en-IN',
        )
        page = await ctx.new_page()
        await page.add_init_script("Object.defineProperty(navigator, 'webdriver', { get: () => false });")

        try:
            resp = await page.goto('https://www.milkbasket.com/', timeout=15000, wait_until='domcontentloaded')
            print(f'Home: status={resp.status}, url={page.url}')
            await page.wait_for_timeout(2000)
            title = await page.title()
            content = await page.content()
            print(f'Title: {title}, Content: {len(content)} chars')
            print(content[:500])
        except Exception as e:
            print(f'Home error: {e}')

        # Check if milkbasket redirects to Country Delight
        print('\n=== COUNTRY DELIGHT SEARCH ===')
        try:
            resp2 = await page.goto('https://www.countrydelight.in/', timeout=15000, wait_until='domcontentloaded')
            print(f'CD Home: status={resp2.status}, url={page.url}')
            await page.wait_for_timeout(2000)
            title2 = await page.title()
            content2 = await page.content()
            print(f'Title: {title2}, Content: {len(content2)} chars')
            
            # Look for search functionality
            data = await page.evaluate("""() => {
                const inputs = document.querySelectorAll('input');
                const searchInfo = [];
                for (const inp of inputs) {
                    searchInfo.push({
                        type: inp.type,
                        placeholder: inp.placeholder,
                        name: inp.name,
                        id: inp.id,
                    });
                }
                return searchInfo;
            }""")
            print(f'Input fields: {data}')
        except Exception as e:
            print(f'CD error: {e}')

        await browser.close()

asyncio.run(test())
