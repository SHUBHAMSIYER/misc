import { test, expect } from '../../src/fixtures/ui.fixtures';
import { buildUser } from '../../src/data/userFactory';
import { expectedLineTotal } from '../../src/data/pricing';

const billing = { country: 'NL', postcode: '1012AB', houseNumber: '12' };

// E2E = a business journey a real customer takes, end to end. We keep very few of them,
// because each one is slow and touches many things. Every rule inside the journey is
// already covered at a lower layer (API / UI tests); the journey proves the pieces connect.

test.describe('customer journeys', () => {
  test(
    'new customer: register -> sign in -> find product -> buy -> order exists',
    { tag: ['@e2e', '@smoke', '@checkout'] },
    async ({ page, registerPage, loginPage, catalogPage, productPage, checkoutPage, inStockProduct, usersApi, invoicesApi }) => {
      const user = buildUser();

      await test.step('register through the UI', async () => {
        await registerPage.open();
        await registerPage.register(user);
        // successful registration lands on the login page
        await expect(page).toHaveURL(/\/auth\/login/);
      });

      await test.step('sign in through the UI', async () => {
        await loginPage.login(user.email, user.password);
        await expect(page).toHaveURL(/\/account/);
      });

      await test.step('find the product by search and open it', async () => {
        await catalogPage.open();
        // Candidate defect SEARCH-1: some multi-word queries return 0 results although the
        // product exists ("Tape Measure 5m", "Claw Hammer with" -> 0, but "Tape Measure",
        // "Claw Hammer" -> found). So search with the first two plain words only;
        // openProduct then selects the exact card by full name.
        const searchTerm = inStockProduct.name
          .split(' ')
          .filter((w) => /^[A-Za-z]{4,}$/.test(w) && w.toLowerCase() !== 'with')
          .slice(0, 2)
          .join(' ');
        await catalogPage.search(searchTerm);
        await catalogPage.openProduct(inStockProduct.name);
        await expect(productPage.name).toContainText(inStockProduct.name);
      });

      await test.step('add to cart and pay', async () => {
        await productPage.addToCart(1);
        await expect(productPage.nav.cartQuantity).toHaveText('1');
        await productPage.nav.cartLink.click();
        await expect(checkoutPage.cartTotal).toContainText(expectedLineTotal(inStockProduct, 1).toFixed(2));
        const invoiceNumber = await checkoutPage.completePurchase(billing);
        expect(invoiceNumber).toMatch(/^INV-\d+$/);

        // Cross-layer proof: the order really exists on the backend for THIS customer.
        const login = await usersApi.login(user.email, user.password);
        const { access_token } = await login.json();
        const invoices = await (await invoicesApi.list(access_token)).json();
        expect(invoices.data.map((i: { invoice_number: string }) => i.invoice_number)).toContain(invoiceNumber);
      });
    },
  );

  test(
    'guest is asked to sign in at checkout, then completes the order',
    { tag: ['@e2e', '@regression', '@checkout'] },
    async ({ registeredUser, loginPage, productPage, checkoutPage, inStockProduct }) => {
      await test.step('guest puts a product in the cart', async () => {
        await productPage.open(inStockProduct.id);
        await productPage.addToCart(1);
        await productPage.nav.cartLink.click();
        await checkoutPage.proceedFromCart.click();
      });

      await test.step('checkout asks the guest to sign in', async () => {
        await expect(loginPage.email).toBeVisible();
        await loginPage.login(registeredUser.credentials.email, registeredUser.credentials.password);
        await expect(checkoutPage.proceedFromSignIn).toBeVisible();
      });

      await test.step('billing and payment', async () => {
        const invoiceNumber = await checkoutPage.completeFromSignIn(billing);
        expect(invoiceNumber).toMatch(/^INV-\d+$/);
      });
    },
  );
});
