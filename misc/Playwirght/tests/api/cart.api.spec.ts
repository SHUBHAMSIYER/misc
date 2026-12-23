import { test, expect } from '../../src/fixtures/api.fixtures';
import type { Cart } from '../../src/api/CartsApi';

test.describe('API - Cart', () => {
  test('creates an empty cart', { tag: ['@smoke', '@api', '@cart'] }, async ({ cartsApi }) => {
    const response = await cartsApi.create();

    expect(response.status()).toBe(201);
    expect((await response.json()).id).toEqual(expect.any(String));
  });

  test('adds a product and shows it in the cart', { tag: ['@smoke', '@api', '@cart'] }, async ({ cartsApi, emptyCartId, inStockProduct }) => {
    const add = await cartsApi.addItem(emptyCartId, inStockProduct.id, 2);
    expect(add.status()).toBe(200);

    const cart: Cart = await (await cartsApi.get(emptyCartId)).json();
    expect(cart.cart_items).toHaveLength(1);
    expect(cart.cart_items[0]).toMatchObject({ product_id: inStockProduct.id, quantity: 2 });
  });

  test('updates the quantity of an item', { tag: ['@regression', '@api', '@cart'] }, async ({ cartsApi, cartWithProduct }) => {
    const { cartId, product } = cartWithProduct;

    const update = await cartsApi.updateQuantity(cartId, product.id, 5);
    expect(update.status()).toBe(200);

    const cart: Cart = await (await cartsApi.get(cartId)).json();
    expect(cart.cart_items[0].quantity).toBe(5);
  });

  test('removes a product from the cart', { tag: ['@regression', '@api', '@cart'] }, async ({ cartsApi, cartWithProduct }) => {
    const { cartId, product } = cartWithProduct;

    const remove = await cartsApi.removeProduct(cartId, product.id);
    expect(remove.status()).toBe(204);

    const cart: Cart = await (await cartsApi.get(cartId)).json();
    expect(cart.cart_items).toHaveLength(0);
  });

  test('carts are isolated from each other', { tag: ['@regression', '@api', '@cart'] }, async ({ cartsApi, cartWithProduct }) => {
    const other = (await (await cartsApi.create()).json()).id as string;

    const cart: Cart = await (await cartsApi.get(other)).json();
    expect(cart.cart_items).toHaveLength(0);
    expect(other).not.toBe(cartWithProduct.cartId);
  });

  // Boundary values for quantity: the rule is "at least 1".
  for (const quantity of [0, -1]) {
    test(`rejects quantity ${quantity} with 422`, { tag: ['@regression', '@api', '@cart'] }, async ({ cartsApi, cartWithProduct }) => {
      const response = await cartsApi.addItem(cartWithProduct.cartId, cartWithProduct.product.id, quantity);

      expect(response.status()).toBe(422);
      expect((await response.json()).errors).toHaveProperty('quantity');
    });
  }

  test('rejects an unknown product with 422', { tag: ['@regression', '@api', '@cart'] }, async ({ cartsApi, cartWithProduct }) => {
    const response = await cartsApi.addItem(cartWithProduct.cartId, 'no-such-product', 1);

    expect(response.status()).toBe(422);
    expect((await response.json()).errors).toHaveProperty('product_id');
  });

  test('returns 404 when adding to an unknown cart', { tag: ['@regression', '@api', '@cart'] }, async ({ cartsApi, inStockProduct }) => {
    const response = await cartsApi.addItem('no-such-cart', inStockProduct.id, 1);

    expect(response.status()).toBe(404);
  });

  test('returns 404 when reading an unknown cart', { tag: ['@regression', '@api', '@cart'] }, async ({ cartsApi }) => {
    const response = await cartsApi.get('no-such-cart');

    expect(response.status()).toBe(404);
  });
});
