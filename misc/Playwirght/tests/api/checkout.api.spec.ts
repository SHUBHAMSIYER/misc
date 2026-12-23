import { test, expect } from '../../src/fixtures/api.fixtures';
import { expectedLineTotal, expectedUnitPrice } from '../../src/data/pricing';

test.describe('API - Checkout (invoices)', () => {
  test('places an order with cash on delivery', { tag: ['@smoke', '@api', '@checkout'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
    const response = await invoicesApi.create(buildInvoice(cartWithProduct.cartId), authToken);

    expect(response.status()).toBe(201);
    const invoice = await response.json();
    expect(invoice.invoice_number).toMatch(/^INV-\d+$/);
    expect(invoice.total).toBeCloseTo(expectedUnitPrice(cartWithProduct.product), 2);
  });

  test('total equals the price the customer pays x quantity', { tag: ['@regression', '@api', '@checkout'] }, async ({ cartsApi, invoicesApi, authToken, emptyCartId, inStockProduct, buildInvoice }) => {
    await cartsApi.addItem(emptyCartId, inStockProduct.id, 3);

    const invoice = await (await invoicesApi.create(buildInvoice(emptyCartId), authToken)).json();

    expect(invoice.total).toBeCloseTo(expectedLineTotal(inStockProduct, 3), 2);
  });

  test('a new order starts as AWAITING_FULFILLMENT and is retrievable', { tag: ['@regression', '@api', '@checkout'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
    const created = await (await invoicesApi.create(buildInvoice(cartWithProduct.cartId), authToken)).json();

    const fetched = await invoicesApi.get(created.id, authToken);

    expect(fetched.status()).toBe(200);
    const invoice = await fetched.json();
    expect(invoice.status).toBe('AWAITING_FULFILLMENT');
    expect(invoice.invoicelines).toHaveLength(1);
  });

  test('the order appears in the user order list', { tag: ['@regression', '@api', '@checkout'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
    const created = await (await invoicesApi.create(buildInvoice(cartWithProduct.cartId), authToken)).json();

    const list = await (await invoicesApi.list(authToken)).json();

    expect(list.total).toBe(1);
    expect(list.data[0].id).toBe(created.id);
  });

  test('requires a token to place an order', { tag: ['@smoke', '@api', '@checkout'] }, async ({ invoicesApi, cartWithProduct, buildInvoice }) => {
    const response = await invoicesApi.create(buildInvoice(cartWithProduct.cartId));

    expect(response.status()).toBe(401);
  });

  test('an order cannot be read without a token', { tag: ['@regression', '@api', '@checkout', '@security'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
    const created = await (await invoicesApi.create(buildInvoice(cartWithProduct.cartId), authToken)).json();

    const response = await invoicesApi.get(created.id);

    expect(response.status()).toBe(401);
  });

  // The eco discount is a business rule in its own right: two explicit, deterministic tests.
  test('an eco-friendly product is discounted by 5% on the invoice', { tag: ['@regression', '@api', '@checkout', '@pricing'] }, async ({ cartsApi, invoicesApi, authToken, emptyCartId, ecoProduct, buildInvoice }) => {
    await cartsApi.addItem(emptyCartId, ecoProduct.id, 1);

    const invoice = await (await invoicesApi.create(buildInvoice(emptyCartId), authToken)).json();

    expect(invoice.total).toBeCloseTo(ecoProduct.price * 0.95, 2);
    expect(invoice.total).toBeLessThan(ecoProduct.price);
  });

  test('a regular product is charged its list price', { tag: ['@regression', '@api', '@checkout', '@pricing'] }, async ({ cartsApi, invoicesApi, authToken, emptyCartId, regularProduct, buildInvoice }) => {
    await cartsApi.addItem(emptyCartId, regularProduct.id, 1);

    const invoice = await (await invoicesApi.create(buildInvoice(emptyCartId), authToken)).json();

    expect(invoice.total).toBeCloseTo(regularProduct.price, 2);
  });
  // Payment methods that need no extra details or that we can satisfy with dummy values.
  const accepted = [
    { method: 'cash-on-delivery', details: {} },
    { method: 'bank-transfer', details: { bank_name: 'Test Bank', account_name: 'Auto Tester', account_number: '1234567890' } },
    { method: 'credit-card', details: { credit_card_number: '1111-1111-1111-1111', expiration_date: '12/2030', cvv: '123', card_holder_name: 'Auto Tester' } },
  ];
  for (const { method, details } of accepted) {
    test(`accepts payment by ${method}`, { tag: ['@regression', '@api', '@checkout'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
      const response = await invoicesApi.create(
        buildInvoice(cartWithProduct.cartId, { payment_method: method, payment_details: details }),
        authToken,
      );

      expect(response.status()).toBe(201);
    });
  }

  test('rejects an unknown payment method with 422', { tag: ['@regression', '@api', '@checkout'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
    const response = await invoicesApi.create(
      buildInvoice(cartWithProduct.cartId, { payment_method: 'bitcoin' }),
      authToken,
    );

    expect(response.status()).toBe(422);
    expect(await response.json()).toHaveProperty('payment_method');
  });

  test('rejects a gift card with a malformed number with 422', { tag: ['@regression', '@api', '@checkout'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
    const response = await invoicesApi.create(
      buildInvoice(cartWithProduct.cartId, {
        payment_method: 'gift-card',
        payment_details: { gift_card_number: '1234567890', validation_code: '1234' },
      }),
      authToken,
    );

    expect(response.status()).toBe(422);
  });

  // billing_state and billing_postal_code are NOT in this list: the spec marks them required
  // but the API accepts their absence (see DEF-6 in known-defects.api.spec.ts).
  for (const field of ['billing_street', 'billing_city', 'billing_country'] as const) {
    test(`rejects an order without ${field}`, { tag: ['@regression', '@api', '@checkout'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
      const invoice: Record<string, unknown> = { ...buildInvoice(cartWithProduct.cartId) };
      delete invoice[field];

      const response = await invoicesApi.create(invoice, authToken);

      expect(response.status()).toBe(422);
      expect(await response.json()).toHaveProperty(field);
    });
  }

  test('rejects an address that does not match the country', { tag: ['@regression', '@api', '@checkout'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
    const response = await invoicesApi.create(
      buildInvoice(cartWithProduct.cartId, { billing_city: 'Nowhereville' }),
      authToken,
    );

    expect(response.status()).toBe(422);
    expect(await response.json()).toHaveProperty('billing_country');
  });

  test('returns 404 for an unknown cart', { tag: ['@regression', '@api', '@checkout'] }, async ({ invoicesApi, authToken, buildInvoice }) => {
    const response = await invoicesApi.create(buildInvoice('no-such-cart'), authToken);

    expect(response.status()).toBe(404);
  });
});


