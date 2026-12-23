import { test, expect } from '../../src/fixtures/ui.fixtures';

test.describe('UI - Catalog and product page', () => {
  test('home page lists products with names and prices', { tag: ['@smoke', '@ui', '@catalog'] }, async ({ catalogPage }) => {
    await catalogPage.open();

    await expect(catalogPage.productNames.first()).toBeVisible();
    expect(await catalogPage.productNames.count()).toBeGreaterThan(0);
    expect(await catalogPage.productPrices.count()).toBe(await catalogPage.productNames.count());
  });

  test('search narrows the list to matching products', { tag: ['@regression', '@ui', '@catalog'] }, async ({ catalogPage }) => {
    await catalogPage.open();
    await expect(catalogPage.productNames.first()).toBeVisible();

    await catalogPage.search('hammer');

    // Web-first retry: wait until EVERY visible name matches, not just the first render.
    await expect
      .poll(async () => {
        const names = await catalogPage.productNames.allTextContents();
        return names.length > 0 && names.every((n) => /hammer/i.test(n));
      })
      .toBe(true);
  });

  test('opening a product shows its detail page', { tag: ['@smoke', '@ui', '@catalog'] }, async ({ page, catalogPage, productPage }) => {
    await catalogPage.open();
    const firstName = (await catalogPage.productNames.first().innerText()).trim();

    await catalogPage.openFirstProduct();

    await expect(page).toHaveURL(/\/product\//);
    // toContainText: eco products show an extra ECO badge inside the name element.
    await expect(productPage.name).toContainText(firstName);
    // Visible, not enabled: whether the first product is purchasable depends on shared stock
    // that other tests (and other people) change. This test is about navigation only.
    await expect(productPage.addToCartButton).toBeVisible();
  });

  test('the UI shows the same product the API returns', { tag: ['@regression', '@ui', '@catalog'] }, async ({ productPage, inStockProduct }) => {
    await productPage.open(inStockProduct.id);

    await expect(productPage.name).toContainText(inStockProduct.name);
    await expect(productPage.unitPrice).toContainText(inStockProduct.price.toFixed(2));
  });

  test('adding a product updates the cart badge', { tag: ['@smoke', '@ui', '@cart'] }, async ({ productPage, inStockProduct }) => {
    await productPage.open(inStockProduct.id);

    await productPage.addToCart(2);

    await expect(productPage.nav.cartQuantity).toHaveText('2');
  });
});


