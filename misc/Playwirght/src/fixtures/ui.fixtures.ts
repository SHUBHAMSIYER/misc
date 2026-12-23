import type { Page } from '@playwright/test';
import { test as apiTest, expect } from './api.fixtures';
import { LoginPage } from '../pages/LoginPage';
import { AccountPage } from '../pages/AccountPage';
import { CatalogPage } from '../pages/CatalogPage';
import { ProductPage } from '../pages/ProductPage';
import { CheckoutPage } from '../pages/CheckoutPage';
import { RegisterPage } from '../pages/RegisterPage';
import type { Product } from '../api/ProductsApi';

interface UiFixtures {
  loginPage: LoginPage;
  accountPage: AccountPage;
  catalogPage: CatalogPage;
  productPage: ProductPage;
  checkoutPage: CheckoutPage;
  registerPage: RegisterPage;

  /**
   * A cart created through the API (1 x an in-stock product) and handed to the browser.
   * The UI keeps its cart id in sessionStorage, so the cart is seeded there before the app
   * loads. Use together with signedInPage for checkout tests.
   */
  seededCart: { cartId: string; product: Product };

  /**
   * The browser page, already signed in as a brand-new user.
   * Setup is done through the API (register + login), then the token is placed in
   * localStorage before the app loads. The login screen is never used, so the test
   * is faster and does not fail when the login screen changes.
   */
  signedInPage: Page;
}

// UI tests extend the API fixtures, so they can also prepare data through the API
// (registeredUser, authToken, cartWithProduct, ...).
export const test = apiTest.extend<UiFixtures>({
  loginPage: async ({ page }, use) => use(new LoginPage(page)),
  accountPage: async ({ page }, use) => use(new AccountPage(page)),
  catalogPage: async ({ page }, use) => use(new CatalogPage(page)),
  productPage: async ({ page }, use) => use(new ProductPage(page)),
  checkoutPage: async ({ page }, use) => use(new CheckoutPage(page)),
  registerPage: async ({ page }, use) => use(new RegisterPage(page)),

  seededCart: async ({ context, cartWithProduct }, use) => {
    await context.addInitScript(({ cartId, quantity }) => {
      // Once per tab, for the same reason as the auth token: do not undo checkout/clear.
      if (!window.sessionStorage.getItem('test-cart-seeded')) {
        window.sessionStorage.setItem('cart_id', cartId);
        window.sessionStorage.setItem('cart_quantity', String(quantity));
        window.sessionStorage.setItem('test-cart-seeded', '1');
      }
    }, { cartId: cartWithProduct.cartId, quantity: 1 });
    await use(cartWithProduct);
  },

  signedInPage: async ({ page, context, authToken }, use) => {
    // Init scripts run before any page script on EVERY document load. Seed only once per
    // tab (sessionStorage flag), otherwise signing out would be undone by the next load.
    await context.addInitScript((token) => {
      if (!window.sessionStorage.getItem('test-session-seeded')) {
        window.localStorage.setItem('auth-token', token);
        window.sessionStorage.setItem('test-session-seeded', '1');
      }
    }, authToken);
    await use(page);
  },
});

export { expect };
