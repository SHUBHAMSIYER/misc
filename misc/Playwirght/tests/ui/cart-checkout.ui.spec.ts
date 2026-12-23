import { test, expect } from '../../src/fixtures/ui.fixtures';
import { expectedLineTotal, expectedUnitPrice } from '../../src/data/pricing';

const billing = { country: 'NL', postcode: '1012AB', houseNumber: '12' };

test.describe('UI - Cart', () => {
  test('a cart prepared through the API is shown in the UI', { tag: ['@smoke', '@ui', '@cart'] }, async ({ signedInPage, seededCart, checkoutPage }) => {
    await checkoutPage.open();

    await expect(checkoutPage.productTitles).toHaveText([seededCart.product.name]);
    await expect(checkoutPage.nav.cartQuantity).toHaveText('1');
  });

  test('cart total equals the price the customer pays', { tag: ['@regression', '@ui', '@cart'] }, async ({ signedInPage, seededCart, checkoutPage }) => {
    await checkoutPage.open();

    await expect(checkoutPage.cartTotal).toContainText(expectedUnitPrice(seededCart.product).toFixed(2));
  });

  test('changing the quantity updates the line price and the total', { tag: ['@regression', '@ui', '@cart'] }, async ({ signedInPage, seededCart, checkoutPage }) => {
    await checkoutPage.open();
    const product = seededCart.product;
    // Observed: the line price is list price x quantity (undiscounted); the eco discount
    // is applied in the cart total.
    const expectedLine = (product.price * 3).toFixed(2);
    const expectedTotal = expectedLineTotal(product, 3).toFixed(2);

    await checkoutPage.quantityInput.fill('3');
    await checkoutPage.quantityInput.press('Tab'); // commit the change

    await expect(checkoutPage.linePrice).toContainText(expectedLine);
    await expect(checkoutPage.cartTotal).toContainText(expectedTotal);
  });
});

test.describe('UI - Checkout', () => {
  test('the app fills street, city and state from the postcode', { tag: ['@regression', '@ui', '@checkout'] }, async ({ signedInPage, seededCart, checkoutPage }) => {
    await checkoutPage.open();
    await checkoutPage.proceedFromCart.click();
    await checkoutPage.proceedFromSignIn.click();

    await checkoutPage.fillBilling(billing);

    await expect(checkoutPage.street).not.toHaveValue('');
    await expect(checkoutPage.city).not.toHaveValue('');
    await expect(checkoutPage.state).not.toHaveValue('');
  });

  test('a signed-in user can place an order, and the API has it', { tag: ['@smoke', '@ui', '@e2e', '@checkout'] }, async ({ signedInPage, seededCart, checkoutPage, invoicesApi, authToken }) => {
    await checkoutPage.open();

    const invoiceNumber = await checkoutPage.completePurchase(billing);

    // Cross-layer verification: the order shown by the UI must exist in the backend.
    const orders = await (await invoicesApi.list(authToken)).json();
    expect(orders.data.map((o: { invoice_number: string }) => o.invoice_number)).toContain(invoiceNumber);
  });

  test('a placed order carries the cart total', { tag: ['@regression', '@ui', '@checkout'] }, async ({ signedInPage, seededCart, checkoutPage, invoicesApi, authToken }) => {
    await checkoutPage.open();
    await checkoutPage.completePurchase(billing);

    const orders = await (await invoicesApi.list(authToken)).json();
    expect(orders.data[0].total).toBeCloseTo(expectedUnitPrice(seededCart.product), 2);
  });
});


