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

        # Intercept network requests to find API calls
        api_calls = []
        def on_response(response):
            url = response.url
            if 'search' in url.lower() or 'product' in url.lower() or 'catalog' in url.lower():
                api_calls.append({'url': url[:150], 'status': response.status})
        page.on('response', on_response)

        print('=== MILKBASKET SEARCH ===')
        try:
            await page.goto('https://www.milkbasket.com/', timeout=15000, wait_until='domcontentloaded')
            await page.wait_for_timeout(2000)

            # Try to find and use search
            search_input = await page.query_selector('input[type="text"], input[placeholder*="search" i], input[placeholder*="Search" i]')
            if search_input:
                print('Found search input, typing...')
                await search_input.click()
                await search_input.fill('basmati rice')
                await page.wait_for_timeout(3000)
            else:
                # Navigate to search URL
                print('No search input found, navigating to /search...')
                await page.goto('https://www.milkbasket.com/search/basmati%20rice', timeout=15000, wait_until='domcontentloaded')
                await page.wait_for_timeout(3000)

            content = await page.content()
            print(f'Content after search: {len(content)} chars')

            # Look for products
            data = await page.evaluate("""() => {
                const prices = [];
                for (const el of document.querySelectorAll('*')) {
                    if (el.children.length > 0) continue;
                    const t = el.textContent?.trim() || '';
                    if (t.match(/^₹/) && t.length < 15) prices.push(t);
                }
                // Look for product-like content
                const imgs = document.querySelectorAll('img[src*="product"], img[src*="cdn"]');
                return {priceCount: prices.length, prices: prices.slice(0, 10), imgCount: imgs.length};
            }""")
            print(f'Prices: {data["priceCount"]}, Images: {data["imgCount"]}')
            if data['prices']:
                print(f'Sample: {data["prices"]}')

            print(f'\nAPI calls intercepted: {len(api_calls)}')
            for ac in api_calls:
                print(f'  {ac["status"]} {ac["url"]}')

        except Exception as e:
            print(f'Error: {e}')

        # Now test Country Delight search
        print('\n=== COUNTRY DELIGHT SEARCH ===')
        api_calls.clear()
        try:
            await page.goto('https://countrydelight.in/', timeout=15000, wait_until='domcontentloaded')
            await page.wait_for_timeout(2000)

            search_input = await page.query_selector('#search_bar')
            if search_input:
                print('Found search bar, typing...')
                await search_input.click()
                await search_input.fill('rice')
                await page.keyboard.press('Enter')
                await page.wait_for_timeout(3000)

                data2 = await page.evaluate("""() => {
                    const prices = [];
                    for (const el of document.querySelectorAll('*')) {
                        if (el.children.length > 0) continue;
                        const t = el.textContent?.trim() || '';
                        if (t.match(/^₹/) && t.length < 15) prices.push(t);
                    }
                    return {url: window.location.href, priceCount: prices.length, prices: prices.slice(0, 10)};
                }""")
                print(f'URL: {data2["url"]}')
                print(f'Prices: {data2["priceCount"]}')
                if data2['prices']:
                    print(f'Sample: {data2["prices"]}')
            else:
                print('No search bar found')

            print(f'\nAPI calls: {len(api_calls)}')
            for ac in api_calls[:10]:
                print(f'  {ac["status"]} {ac["url"]}')

        except Exception as e:
            print(f'Error: {e}')

        await browser.close()

asyncio.run(test())
