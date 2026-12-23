import { test, expect } from '../../src/fixtures/ui.fixtures';
import { env } from '../../config/env';

// The browser calls the API directly. page.route() intercepts those calls so we can force
// states the real backend will not produce on demand: empty list, errors, slowness.
// Routes must be registered BEFORE the page navigates.
const productsEndpoint = `${env.apiUrl}/products**`;

const emptyPage = {
  current_page: 1, data: [], from: null, last_page: 1, per_page: 9, to: null, total: 0,
};

test.describe('UI - Catalog under controlled network conditions', () => {
  test('shows a "no products" message when the API returns an empty list', { tag: ['@regression', '@ui', '@catalog', '@mocked'] }, async ({ page, catalogPage }) => {
    await page.route(productsEndpoint, (route) =>
      route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify(emptyPage) }),
    );

    await catalogPage.open();

    await expect(page.getByTestId('no-results')).toContainText(/no products found/i);
    await expect(catalogPage.productNames).toHaveCount(0);
  });

  test('renders exactly the products the API sends (data from a mock)', { tag: ['@regression', '@ui', '@catalog', '@mocked'] }, async ({ page, catalogPage }) => {
    const mocked = {
      ...emptyPage,
      total: 1,
      from: 1,
      to: 1,
      data: [
        {
          id: 'MOCK-1', name: 'Mocked Hammer', description: 'Only exists in this test', price: 12.34,
          is_location_offer: false, is_rental: false, co2_rating: 'A', in_stock: true, is_eco_friendly: true,
          product_image: { id: 'i1', by_name: 'x', by_url: 'x', source_name: 'x', source_url: 'x', file_name: 'hammer01.avif', title: 'Mocked' },
          category: { id: 'c1', name: 'Hammer', slug: 'hammer' },
          brand: { id: 'b1', name: 'MockBrand' },
        },
      ],
    };
    await page.route(productsEndpoint, (route) =>
      route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify(mocked) }),
    );

    await catalogPage.open();

    await expect(catalogPage.productNames).toHaveText(['Mocked Hammer']);
    await expect(catalogPage.productPrices).toContainText('12.34');
  });

  test('still renders products when the API is slow', { tag: ['@regression', '@ui', '@catalog', '@mocked'] }, async ({ page, catalogPage }) => {
    await page.route(productsEndpoint, async (route) => {
      await new Promise((resolve) => setTimeout(resolve, 3_000)); // 3 s delay, then the real call
      await route.continue();
    });

    await catalogPage.open();

    // Default expect timeout is 5 s; the data arrives after about 3 s, so auto-retry covers it.
    await expect(catalogPage.productNames.first()).toBeVisible();
  });

  test('keeps the request that the UI sends observable', { tag: ['@regression', '@ui', '@catalog', '@mocked'] }, async ({ page, catalogPage }) => {
    const requestPromise = page.waitForRequest((r) => r.url().startsWith(`${env.apiUrl}/products`));

    await catalogPage.open();

    const request = await requestPromise; // listen first, then trigger: registered before open()
    expect(request.url()).toContain(env.apiUrl);
  });

  // KNOWN DEFECT (candidate): on a server error the page is blank and says nothing.
  test('UI-DEF-1: tells the user when the product list fails to load', { tag: ['@ui', '@catalog', '@mocked', '@known-defect'] }, async ({ page, catalogPage }) => {
    test.fail(true, 'Candidate defect: HTTP 500 from the products API leaves a blank page with no message');
    await page.route(productsEndpoint, (route) =>
      route.fulfill({ status: 500, contentType: 'application/json', body: JSON.stringify({ message: 'Something went wrong' }) }),
    );

    await catalogPage.open();

    await expect(page.getByText(/error|went wrong|try again|unavailable|failed/i)).toBeVisible();
  });
});
