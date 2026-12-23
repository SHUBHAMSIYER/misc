import { test, expect } from '../../src/fixtures/api.fixtures';
import type { ProductPage } from '../../src/api/ProductsApi';

// Read-only catalog data is shared and may change, so assertions check PROPERTIES
// (shape, ordering, ranges) and never hard-coded counts or names.

test.describe('API - Product catalog', () => {
  test('lists products with pagination metadata', { tag: ['@smoke', '@api', '@catalog'] }, async ({ productsApi }) => {
    const response = await productsApi.list();

    expect(response.status()).toBe(200);
    const page: ProductPage = await response.json();
    expect(page.current_page).toBe(1);
    expect(page.data.length).toBeGreaterThan(0);
    expect(page.data.length).toBeLessThanOrEqual(page.per_page);
    expect(page.total).toBeGreaterThanOrEqual(page.data.length);
    expect(page.last_page).toBeGreaterThanOrEqual(1);
  });

  test('every product has the expected shape', { tag: ['@regression', '@api', '@catalog'] }, async ({ productsApi }) => {
    const page: ProductPage = await (await productsApi.list()).json();

    for (const product of page.data) {
      expect(product).toMatchObject({
        id: expect.any(String),
        name: expect.any(String),
        price: expect.any(Number),
        in_stock: expect.any(Boolean),
        category: { name: expect.any(String) },
        brand: { name: expect.any(String) },
      });
      expect(product.price).toBeGreaterThan(0);
    }
  });

  test('page 2 returns different products than page 1', { tag: ['@regression', '@api', '@catalog'] }, async ({ productsApi }) => {
    const first: ProductPage = await (await productsApi.list({ page: 1 })).json();
    const second: ProductPage = await (await productsApi.list({ page: 2 })).json();

    expect(second.current_page).toBe(2);
    const firstIds = new Set(first.data.map((p) => p.id));
    expect(second.data.every((p) => !firstIds.has(p.id))).toBe(true);
  });

  test('price filter returns only products inside the range', { tag: ['@regression', '@api', '@catalog'] }, async ({ productsApi }) => {
    const response = await productsApi.list({ between: 'price,1,20' });

    const page: ProductPage = await response.json();
    expect(page.data.length).toBeGreaterThan(0);
    for (const product of page.data) {
      expect(product.price).toBeGreaterThanOrEqual(1);
      expect(product.price).toBeLessThanOrEqual(20);
    }
  });

  test('sorting by price ascending returns prices in order', { tag: ['@regression', '@api', '@catalog'] }, async ({ productsApi }) => {
    const page: ProductPage = await (await productsApi.list({ sort: 'price' })).json();

    const prices = page.data.map((p) => p.price);
    expect(prices).toEqual([...prices].sort((a, b) => a - b));
  });

  test('gets a single product by id', { tag: ['@smoke', '@api', '@catalog'] }, async ({ productsApi }) => {
    const page: ProductPage = await (await productsApi.list()).json();
    const expected = page.data[0];

    const response = await productsApi.get(expected.id);

    expect(response.status()).toBe(200);
    const product = await response.json();
    expect(product.id).toBe(expected.id);
    expect(product.name).toBe(expected.name);
  });

  test('returns 404 for a product that does not exist', { tag: ['@regression', '@api', '@catalog'] }, async ({ productsApi }) => {
    const response = await productsApi.get('does-not-exist');

    expect(response.status()).toBe(404);
  });

  test('search returns results for a known term', { tag: ['@regression', '@api', '@catalog'] }, async ({ productsApi }) => {
    const response = await productsApi.search('hammer');

    expect(response.status()).toBe(200);
    const page: ProductPage = await response.json();
    expect(page.data.length).toBeGreaterThan(0);
    expect(page.data.some((p) => p.name.toLowerCase().includes('hammer'))).toBe(true);
  });

  test('search with no match returns an empty list, not an error', { tag: ['@regression', '@api', '@catalog'] }, async ({ productsApi }) => {
    const response = await productsApi.search('zzzzqqqq-no-such-product');

    expect(response.status()).toBe(200);
    const page: ProductPage = await response.json();
    expect(page.data).toHaveLength(0);
  });
});
