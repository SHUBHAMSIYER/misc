// Purpose: find out whether the intermittent 422 "city does not belong to the selected country"
//          comes from the backend under concurrent load (same valid payload, API only, no browser).
// Triggered by: user request "next" (Step 8) - 422 reproduced at --workers=4 in Step 7/8 runs.
import { request } from '@playwright/test';
import { randomUUID } from 'node:crypto';

const base = 'https://api.practicesoftwaretesting.com';
const ctx = await request.newContext({ baseURL: base, extraHTTPHeaders: { Accept: 'application/json' } });

const products = (await (await ctx.get('/products?page=1')).json()).data.filter((p) => p.in_stock);
const lookup = await (await ctx.get('/postcode-lookup', { params: { country: 'NL', postcode: '1012AB', house_number: '12' } })).json();
console.log('lookup result:', JSON.stringify(lookup));

async function flow(i) {
  const id = randomUUID().replace(/-/g, '').slice(0, 10);
  const email = `probe.${id}@example.com`;
  const password = `Zq!${id}#7Kx`;
  const reg = await ctx.post('/users/register', { data: { first_name: 'P', last_name: 'T', email, password, dob: '1990-01-01', phone: '0987654321', address: { street: 'S', house_number: '1', city: 'C', state: 'S', country: 'NL', postal_code: '1234AA' } } });
  const { access_token } = await (await ctx.post('/users/login', { data: { email, password } })).json();
  const auth = { Authorization: `Bearer ${access_token}` };
  const cart = await (await ctx.post('/carts')).json();
  await ctx.post(`/carts/${cart.id}`, { data: { product_id: products[i % products.length].id, quantity: 1 } });
  const inv = await ctx.post('/invoices', { headers: auth, data: { billing_street: lookup.street + ' ' + lookup.house_number, billing_city: lookup.city, billing_state: lookup.state, billing_country: lookup.country, billing_postal_code: lookup.postcode, payment_method: 'cash-on-delivery', cart_id: cart.id, payment_details: {} } });
  return { status: inv.status(), body: inv.status() === 201 ? '' : (await inv.text()).slice(0, 160) };
}

for (const concurrency of [1, 4, 8]) {
  const results = await Promise.all(Array.from({ length: concurrency * 2 }, (_, i) => flow(i)));
  const bad = results.filter((r) => r.status !== 201);
  console.log(`concurrency ${concurrency * 2} flows: ${results.length - bad.length} x 201, ${bad.length} failed`, bad.slice(0, 2));
}
await ctx.dispose();

