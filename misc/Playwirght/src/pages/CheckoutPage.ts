import { expect, type Locator, type Page } from '@playwright/test';
import { NavBar } from './components/NavBar';

export interface BillingInput {
  country: string; // option value, e.g. 'NL'
  postcode: string;
  houseNumber: string;
}

// The Toolshop checkout is ONE page with four steps: cart -> sign-in -> billing -> payment.
export class CheckoutPage {
  readonly nav: NavBar;

  // step 1: cart
  readonly productTitles: Locator;
  readonly quantityInput: Locator;
  readonly linePrice: Locator;
  readonly cartTotal: Locator;
  readonly proceedFromCart: Locator;

  // step 2: sign-in (a signed-in user just continues)
  readonly proceedFromSignIn: Locator;

  // step 3: billing
  readonly country: Locator;
  readonly postcode: Locator;
  readonly houseNumber: Locator;
  readonly street: Locator;
  readonly city: Locator;
  readonly state: Locator;
  readonly proceedFromBilling: Locator;

  // step 4: payment
  readonly paymentMethod: Locator;
  readonly finishButton: Locator;
  readonly paymentSuccess: Locator;
  readonly orderConfirmation: Locator;

  constructor(private readonly page: Page) {
    this.nav = new NavBar(page);

    this.productTitles = page.getByTestId('product-title');
    this.quantityInput = page.getByTestId('product-quantity');
    this.linePrice = page.getByTestId('line-price');
    this.cartTotal = page.getByTestId('cart-total');
    this.proceedFromCart = page.getByTestId('proceed-1');

    this.proceedFromSignIn = page.getByTestId('proceed-2');

    this.country = page.getByTestId('country');
    this.postcode = page.getByTestId('postal_code');
    this.houseNumber = page.getByTestId('house_number');
    this.street = page.getByTestId('street');
    this.city = page.getByTestId('city');
    this.state = page.getByTestId('state');
    this.proceedFromBilling = page.getByTestId('proceed-3');

    this.paymentMethod = page.getByTestId('payment-method');
    this.finishButton = page.getByTestId('finish');
    this.paymentSuccess = page.getByTestId('payment-success-message');
    this.orderConfirmation = page.getByText(/Thanks for your order/);
  }

  async open(): Promise<void> {
    await this.page.goto('/checkout');
  }

  /**
   * Fills country / postcode / house number; the app then fills street, city and state.
   *
   * Two app behaviours make this racy (found by stress runs, see Step 8 notes):
   *  1. The form is PREFILLED from the user's saved profile address, and the app fires its
   *     own lookup for that old address. Typing before the prefill lands gets overwritten.
   *  2. A late lookup response can overwrite fields filled by a newer one.
   * So: wait for the prefill, fill, wait for the lookup of OUR address, then check the form
   * shows exactly what that response says.
   */
  async fillBilling({ country, postcode, houseNumber }: BillingInput): Promise<void> {
    // The prefill can land (and reset our values) at any moment, so the whole
    // fill-and-verify block is retried until the form is stable and correct.
    await expect(async () => {
      const ourLookup = this.page.waitForResponse(
        (r) =>
          r.url().includes('/postcode-lookup') &&
          r.url().includes(`postcode=${postcode}`) &&
          r.url().includes(`house_number=${houseNumber}`),
        { timeout: 5_000 },
      );
      ourLookup.catch(() => {}); // avoid an unhandled rejection if an earlier line throws first
      await this.country.selectOption(country);
      await this.postcode.fill(postcode);
      await this.houseNumber.fill(houseNumber);
      const address = await (await ourLookup).json();

      await expect(this.postcode).toHaveValue(postcode, { timeout: 2_000 });
      await expect(this.street).toHaveValue(address.street, { timeout: 2_000 });
      await expect(this.city).toHaveValue(address.city, { timeout: 2_000 });
      await expect(this.state).toHaveValue(address.state, { timeout: 2_000 });
    }).toPass({ timeout: 40_000 });
  }
  /** Cart -> sign-in -> billing -> payment -> confirmed order. Returns the invoice number. */
  async completePurchase(billing: BillingInput, method = 'cash-on-delivery'): Promise<string> {
    await this.proceedFromCart.click();
    return this.completeFromSignIn(billing, method);
  }

  /** For a user who is already on the sign-in step and now signed in: continue to the end. */
  async completeFromSignIn(billing: BillingInput, method = 'cash-on-delivery'): Promise<string> {
    await this.proceedFromSignIn.click();
    await this.fillBilling(billing);
    await this.proceedFromBilling.click();
    await this.paymentMethod.selectOption(method);
    await this.finishButton.click(); // "Check payment"
    await expect(this.paymentSuccess).toBeVisible();
    // Listen for the order request BEFORE clicking, then assert its result. If the backend
    // is slow or rejects the order, the failure says so instead of "text not found".
    const orderResponse = this.page.waitForResponse(
      (r) => r.url().endsWith('/invoices') && r.request().method() === 'POST',
      { timeout: 30_000 },
    );
    await this.finishButton.click(); // "Confirm"
    const response = await orderResponse;
    expect(response.status(), `order request failed: ${await response.text()}`).toBe(201);
    await expect(this.orderConfirmation).toBeVisible();
    const text = await this.orderConfirmation.innerText();
    const match = text.match(/INV-\d+/);
    if (!match) throw new Error(`No invoice number in confirmation text: "${text}"`);
    return match[0];
  }
}


