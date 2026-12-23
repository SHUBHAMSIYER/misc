// Purpose: Observe how the Toolshop UI renders an empty product list, a 500 error, and a slow response (mocked with page.route).
// Triggered by: user request "next" for Step 6 (UI depth). Local mocking only; no changes to shared data.
import { chromium, selectors } from '@playwright/test';
selectors.setTestIdAttribute('data-test');

const browser = await chromium.launch();

async function observe(label, handler, afterMs = 2500) {
  const context = await browser.newContext({ baseURL: 'https://practicesoftwaretesting.com' });
  const page = await context.newPage();
  page.setDefaultTimeout(15000);
  await page.route('**/api.practicesoftwaretesting.com/products**', handler);
  await page.goto('/');
  await page.waitForTimeout(afterMs);
  const info = await page.evaluate(() => ({
    cards: document.querySelectorAll('[data-test="product-name"]').length,
    ids: [...new Set([...document.querySelectorAll('[data-test]')].map((e) => e.getAttribute('data-test')))].filter((s) => /no-|empty|error|alert|spinner|loading|result|message/i.test(s)),
    text: document.body.innerText.replace(/\s+/g, ' ').match(/(no products[^.]*\.|something went wrong[^.]*\.|error[^.]*\.|loading[^.]*\.)/i)?.[0] ?? null,
  }));
  console.log(`\n--- ${label}\n`, JSON.stringify(info));
  await context.close();
}

await observe('EMPTY list', (route) => route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ current_page: 1, data: [], from: null, last_page: 1, per_page: 9, to: null, total: 0 }) }));
await observe('500 error', (route) => route.fulfill({ status: 500, contentType: 'application/json', body: JSON.stringify({ message: 'Something went wrong' }) }));
await observe('SLOW (4s) - observed at 1s', async (route) => { await new Promise((r) => setTimeout(r, 4000)); await route.continue(); }, 1000);
await observe('network ABORT', (route) => route.abort('failed'));
await browser.close();
