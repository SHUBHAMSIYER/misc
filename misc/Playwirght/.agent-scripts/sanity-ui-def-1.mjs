// Purpose: Sanity-check that UI-DEF-1 fails for the RIGHT reason (no error text on a mocked 500), not due to a bad locator.
// Triggered by: user request "next" for Step 6. Local mocking only.
import { chromium, selectors } from '@playwright/test';
selectors.setTestIdAttribute('data-test');

const browser = await chromium.launch();
const page = await browser.newPage({ baseURL: 'https://practicesoftwaretesting.com' });
await page.route('**/api.practicesoftwaretesting.com/products**', (r) => r.fulfill({ status: 500, contentType: 'application/json', body: '{"message":"Something went wrong"}' }));
await page.goto('/');
await page.waitForTimeout(3000);
const matches = await page.getByText(/error|went wrong|try again|unavailable|failed/i).count();
console.log('error-like text matches on page under mocked 500:', matches);
console.log('product cards:', await page.getByTestId('product-name').count());
console.log('control - same locator on a healthy page:');
const healthy = await browser.newPage({ baseURL: 'https://practicesoftwaretesting.com' });
await healthy.goto('/');
await healthy.getByTestId('product-name').first().waitFor();
console.log('  error-like matches (should be 0):', await healthy.getByText(/error|went wrong|try again|unavailable|failed/i).count());
await browser.close();
