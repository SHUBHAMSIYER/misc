import { test, expect } from '../../src/fixtures/api.fixtures';

// KNOWN-DEFECT TESTS
// Each test asserts the CORRECT behaviour and is marked test.fail(): it is expected to fail
// while the defect exists. Effects:
//   - The pipeline stays green (the defect is known and triaged).
//   - The defect stays documented and executable.
//   - The moment the product is fixed, the test "unexpectedly passes" and fails the run,
//     telling us to remove the marker and promote it to a normal regression test.
//
// These are CANDIDATE defects found by exploration. Each one needs confirming against the
// requirements before an IR is raised (some may be intended behaviour of a demo app).

test.describe('Known defects (candidate IRs)', () => {
  test('DEF-1: out-of-stock product can be added to a cart', { tag: ['@api', '@cart', '@known-defect'] }, async ({ cartsApi, emptyCartId, outOfStockProduct }) => {
    test.fail(true, 'Candidate defect: API accepts out-of-stock products; only the UI disables the button');

    const response = await cartsApi.addItem(emptyCartId, outOfStockProduct.id, 1);

    expect(response.status()).toBeGreaterThanOrEqual(400);
  });

  test('DEF-2: out-of-stock product can be checked out', { tag: ['@api', '@checkout', '@known-defect'] }, async ({ cartsApi, invoicesApi, authToken, emptyCartId, outOfStockProduct, buildInvoice }) => {
    test.fail(true, 'Candidate defect: an order can be placed for a product that is out of stock');

    await cartsApi.addItem(emptyCartId, outOfStockProduct.id, 1);
    const response = await invoicesApi.create(buildInvoice(emptyCartId), authToken);

    expect(response.status()).toBeGreaterThanOrEqual(400);
  });

  test('DEF-3: an empty cart can be checked out', { tag: ['@api', '@checkout', '@known-defect'] }, async ({ invoicesApi, authToken, emptyCartId, buildInvoice }) => {
    test.fail(true, 'Candidate defect: an order with total 0 is created from an empty cart');

    const response = await invoicesApi.create(buildInvoice(emptyCartId), authToken);

    expect(response.status()).toBe(422);
  });

  test('DEF-4: the same cart can be turned into two orders', { tag: ['@api', '@checkout', '@known-defect'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
    test.fail(true, 'Candidate defect: a cart is not consumed by checkout, so it can be invoiced twice');

    const first = await invoicesApi.create(buildInvoice(cartWithProduct.cartId), authToken);
    expect(first.status()).toBe(201);
    const second = await invoicesApi.create(buildInvoice(cartWithProduct.cartId), authToken);

    expect(second.status()).toBeGreaterThanOrEqual(400);
  });

  test('DEF-5: credit card without details returns 422, not a server error', { tag: ['@api', '@checkout', '@known-defect'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
    test.fail(true, 'Candidate defect: client input error produces HTTP 500 "Something went wrong"');

    const response = await invoicesApi.create(
      buildInvoice(cartWithProduct.cartId, { payment_method: 'credit-card', payment_details: {} }),
      authToken,
    );

    expect(response.status()).toBe(422);
  });

  // Spec-versus-implementation mismatch: the OpenAPI document lists these as required.
  for (const field of ['billing_state', 'billing_postal_code'] as const) {
    test(`DEF-6: ${field} is required by the spec but not enforced`, { tag: ['@api', '@checkout', '@known-defect'] }, async ({ invoicesApi, authToken, cartWithProduct, buildInvoice }) => {
      test.fail(true, `Candidate defect: spec says ${field} is required, API accepts the order without it`);
      const invoice: Record<string, unknown> = { ...buildInvoice(cartWithProduct.cartId) };
      delete invoice[field];

      const response = await invoicesApi.create(invoice, authToken);

      expect(response.status()).toBe(422);
    });
  }
});
