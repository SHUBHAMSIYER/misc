import { test, expect } from '../../src/fixtures/api.fixtures';
import { buildUser } from '../../src/data/userFactory';

test.describe('API - Favorites', () => {
  test('requires a token to list favorites', { tag: ['@regression', '@api', '@favorites'] }, async ({ favoritesApi }) => {
    const response = await favoritesApi.list();

    expect(response.status()).toBe(401);
  });

  test('adds a favorite and lists it', { tag: ['@smoke', '@api', '@favorites'] }, async ({ favoritesApi, authToken, registeredUser, inStockProduct }) => {
    const add = await favoritesApi.add(inStockProduct.id, authToken);
    expect(add.status()).toBe(201);
    expect(await add.json()).toMatchObject({ product_id: inStockProduct.id, user_id: registeredUser.id });

    const list = await (await favoritesApi.list(authToken)).json();
    expect(list.map((f: { product_id: string }) => f.product_id)).toContain(inStockProduct.id);
  });

  test('rejects adding the same favorite twice with 409', { tag: ['@regression', '@api', '@favorites'] }, async ({ favoritesApi, authToken, inStockProduct }) => {
    await favoritesApi.add(inStockProduct.id, authToken);

    const again = await favoritesApi.add(inStockProduct.id, authToken);

    expect(again.status()).toBe(409);
  });

  test('removes a favorite', { tag: ['@regression', '@api', '@favorites'] }, async ({ favoritesApi, authToken, inStockProduct }) => {
    const created = await (await favoritesApi.add(inStockProduct.id, authToken)).json();

    const remove = await favoritesApi.remove(created.id, authToken);
    expect(remove.status()).toBe(204);

    const list = await (await favoritesApi.list(authToken)).json();
    expect(list).toHaveLength(0);
  });

  test('favorites are private to each user', { tag: ['@regression', '@api', '@favorites', '@security'] }, async ({ favoritesApi, usersApi, authToken, inStockProduct }) => {
    await favoritesApi.add(inStockProduct.id, authToken);

    // A second, completely separate user must not see the first user's favorites.
    const other = buildUser();
    await usersApi.register(other);
    const otherToken = (await (await usersApi.login(other.email, other.password)).json()).access_token;

    const list = await (await favoritesApi.list(otherToken)).json();
    expect(list).toHaveLength(0);
  });
});
