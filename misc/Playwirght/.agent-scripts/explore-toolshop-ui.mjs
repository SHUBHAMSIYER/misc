// Purpose: Discover test-id attributes, URLs and flow steps of the Toolshop UI before writing page objects.
// Triggered by: user request "next" for Step 5 (UI foundation). Uses a throwaway API-created user. Read-only on shared data.
import { chromium } from '@playwright/test';
import { randomUUID } from 'node:crypto';

const UI = 'https://practicesoftwaretesting.com';
const API = 'https://api.practicesoftwaretesting.com';

const email = `explore.${randomUUID().replace(/-/g, '').slice(0, 8)}@example.com`;
const password = `Zq!${randomUUID().replace(/-/g, '').slice(0, 10)}#7Kx`;

async function api(path, data, headers = {}) {
  const r = await fetch(API + path, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json', ...headers },
    body: JSON.stringify(data),
  });
  return r.json();
}

await api('/users/register', {
  first_name: 'Explore', last_name: 'User', email, password, dob: '1990-01-01', phone: '0987654321',
  address: { street: 'Street 1', house_number: '12', city: 'City', state: 'State', country: 'NL', postal_code: '1234AA' },
});

const browser = await chromium.launch();
const page = await browser.newPage();
page.setDefaultTimeout(15000);

async function dump(label) {
  await page.waitForTimeout(1500);
  const info = await page.evaluate(() => ({
    url: location.pathname + location.search,
    attrs: [...new Set([...document.querySelectorAll('[data-test]')].map((e) => `${e.tagName.toLowerCase()}[data-test=${e.getAttribute('data-test')}]`))].slice(0, 60),
  }));
  console.log(`\n=== ${label}\n${info.url}\n${info.attrs.join('\n')}`);
}

await page.goto(UI + '/auth/login'); await page.getByTestId('email').waitFor().catch(() => {});


await page.getByPlaceholder('Your email').fill(email);
await page.getByPlaceholder('Your password').fill(password);
await page.getByRole('button', { name: 'Login' }).click();
await page.waitForURL(/account/);


const storage = await page.context().storageState();
console.log('\n=== storage after UI login');
console.log('cookies:', storage.cookies.map((c) => c.name));
for (const o of storage.origins) console.log('origin', o.origin, 'localStorage keys:', o.localStorage.map((l) => `${l.name}(len ${l.value.length})`));

await page.goto(UI + '/');

await page.locator('[data-test^="product-"]').first().click();
await page.waitForURL(/product\//);
await dump('product detail');
await page.locator('[data-test="add-to-cart"]').click();
await page.waitForTimeout(800);
await page.goto(UI + '/checkout');
await dump('checkout step 1 (cart)');
await page.locator('[data-test="proceed-1"]').click();
await dump('checkout step 2 (signed in)');
await page.locator('[data-test="proceed-2"]').click().catch(() => {});
await dump('checkout step 3 (billing address)');

await browser.close();

