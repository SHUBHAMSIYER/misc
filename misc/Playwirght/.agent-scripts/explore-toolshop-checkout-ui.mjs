// Purpose: Walk the Toolshop checkout wizard (cart -> sign-in step -> billing -> payment -> confirmation) and record test ids/text.
// Triggered by: user request "next" for Step 6 (UI depth). Throwaway API-created user + cart; no shared-data edits.
import { chromium, selectors } from '@playwright/test';
selectors.setTestIdAttribute('data-test');
import { randomUUID } from 'node:crypto';

const UI = 'https://practicesoftwaretesting.com';
const API = 'https://api.practicesoftwaretesting.com';
const j = { 'Content-Type': 'application/json', Accept: 'application/json' };
const email = `explore.${randomUUID().replace(/-/g, '').slice(0, 8)}@example.com`;
const password = `Zq!${randomUUID().replace(/-/g, '').slice(0, 10)}#7Kx`;

await fetch(API + '/users/register', { method: 'POST', headers: j, body: JSON.stringify({
  first_name: 'Explore', last_name: 'User', email, password, dob: '1990-01-01', phone: '0987654321',
  address: { street: 'Street 1', house_number: '12', city: 'City', state: 'State', country: 'NL', postal_code: '1234AA' } }) });
const token = (await (await fetch(API + '/users/login', { method: 'POST', headers: j, body: JSON.stringify({ email, password }) })).json()).access_token;

const browser = await chromium.launch();
const context = await browser.newContext({ baseURL: UI });
await context.addInitScript((t) => { if (!sessionStorage.getItem('s')) { localStorage.setItem('auth-token', t); sessionStorage.setItem('s', '1'); } }, token);
const page = await context.newPage();
page.setDefaultTimeout(15000);
const noise = /data-test=(nav-|lang-|footer-|chat-|live-|notification|course-promo|category-|brand-)/;

async function dump(label) {
  await page.waitForTimeout(1500);
  const info = await page.evaluate(() => ({
    url: location.pathname,
    ids: [...new Set([...document.querySelectorAll('[data-test]')].map((e) => `${e.tagName.toLowerCase()}[${e.getAttribute('data-test')}]` + (e.children.length === 0 && e.textContent.trim() ? ` "${e.textContent.trim().slice(0, 70)}"` : '')))],
  }));
  console.log(`\n=== ${label}  (${info.url})`);
  console.log(info.ids.filter((a) => !noise.test(a)).join('\n'));
}

await page.goto('/');
await page.getByTestId('product-name').first().waitFor();
await page.getByTestId('product-name').first().click();
await page.getByTestId('add-to-cart').click();
await page.waitForTimeout(800);
await page.goto('/checkout');
await dump('step 1: cart');

await page.getByTestId('proceed-1').click();
await dump('step 2: sign-in step (already signed in)');
await page.getByTestId('proceed-2').click();

await page.getByTestId('country').selectOption('NL').catch((e) => console.log('country select err', e.message.split('\n')[0]));
await page.getByTestId('postal_code').fill('1012AB');
await page.getByTestId('house_number').fill('12');
await page.waitForTimeout(2500);
await dump('step 3: billing (after postcode lookup)');
console.log('street/city/state values:', await page.getByTestId('street').inputValue(), '|', await page.getByTestId('city').inputValue(), '|', await page.getByTestId('state').inputValue());
console.log('country options:', (await page.getByTestId('country').locator('option').allTextContents()).slice(0, 6));

await page.getByTestId('proceed-3').click();
await dump('step 4: payment');
const methods = await page.getByTestId('payment-method').locator('option').evaluateAll((o) => o.map((x) => `${x.value}=${x.textContent.trim()}`));
console.log('payment methods:', methods);

await page.getByTestId('payment-method').selectOption('cash-on-delivery');
await page.waitForTimeout(500);
await dump('step 4: payment (cash on delivery)');
await page.getByTestId('finish').click();
await dump('after finish (confirmation)');
console.log('body text (confirmation):', (await page.locator('app-checkout, main, body').first().innerText()).replace(/\s+/g, ' ').slice(0, 400));

await page.getByTestId('finish').click();
await page.waitForTimeout(2500);
console.log('FINAL url:', page.url());
console.log('FINAL ids:', (await page.evaluate(() => [...new Set([...document.querySelectorAll('[data-test]')].map((e) => e.getAttribute('data-test') + (e.children.length === 0 && e.textContent.trim() ? ' = ' + e.textContent.trim().slice(0, 90) : '')))].filter((s) => !/^(nav-|lang-|footer-|chat-|live-|notification|course-promo)/.test(s)))).join('\n'));
console.log('FINAL TEXT:', (await page.locator('app-checkout').first().innerText().catch(() => page.locator('body').innerText())).replace(/\s+/g, ' ').slice(0, 500));
await browser.close();



