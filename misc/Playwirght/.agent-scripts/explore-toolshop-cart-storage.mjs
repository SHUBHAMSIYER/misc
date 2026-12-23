// Purpose: Find where the Toolshop UI keeps the cart id (key names only) so tests can seed a cart through the API.
// Triggered by: user request "next" for Step 6 (UI depth). Own throwaway browser; prints key names and lengths, not values.
import { chromium, selectors } from '@playwright/test';
selectors.setTestIdAttribute('data-test');

const browser = await chromium.launch();
const page = await browser.newPage({ baseURL: 'https://practicesoftwaretesting.com' });
page.setDefaultTimeout(15000);
await page.goto('/');
await page.getByTestId('product-name').first().click();
await page.getByTestId('add-to-cart').click();
await page.waitForTimeout(1500);
const keys = await page.evaluate(() => ({
  local: Object.keys(localStorage).map((k) => `${k}(len ${localStorage.getItem(k).length})`),
  session: Object.keys(sessionStorage).map((k) => `${k}(len ${sessionStorage.getItem(k).length})`),
}));
console.log('localStorage:', keys.local);
console.log('sessionStorage:', keys.session);
const cartCalls = [];
page.on('request', (r) => { if (r.url().includes('/carts')) cartCalls.push(`${r.method()} ${r.url().replace('https://api.practicesoftwaretesting.com', '')}`); });
await page.goto('/checkout');
await page.waitForTimeout(1500);
console.log('cart requests on /checkout load:', cartCalls);
await browser.close();
