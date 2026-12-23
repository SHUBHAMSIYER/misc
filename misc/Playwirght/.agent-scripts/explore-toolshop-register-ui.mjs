// Purpose: discover test ids on the registration page and the account invoices page for the E2E journey (Step 7).
// Triggered by: user request "next" (Step 7 - E2E journeys).
import { chromium, selectors } from '@playwright/test';
selectors.setTestIdAttribute('data-test');
const b = await chromium.launch();
const p = await b.newPage();
await p.goto('https://practicesoftwaretesting.com/auth/register');
await p.getByTestId('register-submit').waitFor();
console.log(await p.$$eval('[data-test]', els => els.map(e => `${e.tagName}:${e.getAttribute('data-test')}:${e.getAttribute('type')??''}`).join('\n')));
console.log('countries:', await p.$$eval('[data-test="country"] option', o => o.slice(0,5).map(x=>x.value+'='+x.textContent).join('|')));
await b.close();
