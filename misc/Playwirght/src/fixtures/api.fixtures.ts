import { test as base, expect, type APIRequestContext } from '@playwright/test';
import { env } from '../../config/env';
import { UsersApi } from '../api/UsersApi';
import { ProductsApi, type Product, type ProductPage } from '../api/ProductsApi';
import { CartsApi } from '../api/CartsApi';
import { FavoritesApi } from '../api/FavoritesApi';
import { InvoicesApi, type BillingAddress, type InvoiceRequest } from '../api/InvoicesApi';
import { buildUser, type NewUser } from '../data/userFactory';

export interface RegisteredUser {
  id: string;
  credentials: NewUser; // what we sent (includes the password we generated)
}

interface ApiFixtures {
  /** Request context that ALWAYS targets the API (UI projects have the website as baseURL). */
  apiRequest: APIRequestContext;
  usersApi: UsersApi;
  productsApi: ProductsApi;
  cartsApi: CartsApi;
  favoritesApi: FavoritesApi;
  invoicesApi: InvoicesApi;

  /** A brand-new user created through the API for THIS test only. */
  registeredUser: RegisteredUser;
  /** Bearer token for registeredUser (valid ~5 minutes). */
  authToken: string;

  /** A product that is currently in stock (read from the live catalog). */
  inStockProduct: Product;
  /** An in-stock product that gets the eco discount (is_eco_friendly = true). */
  ecoProduct: Product;
  /** An in-stock product with no discount (is_eco_friendly = false). */
  regularProduct: Product;
  /** A product that is currently out of stock; the test is skipped if none exists. */
  outOfStockProduct: Product;
  /** A new empty cart. */
  emptyCartId: string;
  /** A new cart already holding 1 x inStockProduct. */
  cartWithProduct: { cartId: string; product: Product };
  /** A valid billing address obtained from the postcode lookup. */
  billingAddress: BillingAddress;
  /** Builds a valid invoice request for a cart; override any field to break it. */
  buildInvoice: (cartId: string, overrides?: Partial<InvoiceRequest>) => InvoiceRequest;
}

// Walks the catalog pages until one product matches. Read-only, shared data.
async function findProduct(
  productsApi: ProductsApi,
  predicate: (p: Product) => boolean,
): Promise<Product | undefined> {
  let page = 1;
  let lastPage = 1;
  do {
    const body: ProductPage = await (await productsApi.list({ page })).json();
    lastPage = body.last_page;
    const match = body.data.find(predicate);
    if (match) return match;
    page += 1;
  } while (page <= lastPage);
  return undefined;
}

// Picks a RANDOM in-stock product using at most two requests (random page, random item).
// Why random: the shop decrements stock when an order is placed. Tests that always buy the
// same product drain it, then every later test sees "Out of stock" (shared mutable state).
// Spreading purchases over the catalog avoids that coupling.
async function randomInStockProduct(
  productsApi: ProductsApi,
  matches: (p: Product) => boolean = () => true,
): Promise<Product | undefined> {
  const first: ProductPage = await (await productsApi.list({ page: 1 })).json();
  const page = 1 + Math.floor(Math.random() * first.last_page);
  const body: ProductPage = page === 1 ? first : await (await productsApi.list({ page })).json();
  const candidates = body.data.filter((p) => p.in_stock && matches(p));
  if (candidates.length === 0) return findProduct(productsApi, (p) => p.in_stock && matches(p));
  return candidates[Math.floor(Math.random() * candidates.length)];
}

export const test = base.extend<ApiFixtures>({
  // Dedicated API context: same behaviour from API tests and from UI tests that need API setup.
  apiRequest: async ({ playwright }, use) => {
    const context = await playwright.request.newContext({
      baseURL: env.apiUrl,
      // Without this header the Laravel API redirects validation errors to a misleading 404.
      extraHTTPHeaders: { Accept: 'application/json' },
    });
    await use(context);
    await context.dispose();
  },

  usersApi: async ({ apiRequest }, use) => use(new UsersApi(apiRequest)),
  productsApi: async ({ apiRequest }, use) => use(new ProductsApi(apiRequest)),
  cartsApi: async ({ apiRequest }, use) => use(new CartsApi(apiRequest)),
  favoritesApi: async ({ apiRequest }, use) => use(new FavoritesApi(apiRequest)),
  invoicesApi: async ({ apiRequest }, use) => use(new InvoicesApi(apiRequest)),

  // Setup through the API: fast, and independent of every other test.
  registeredUser: async ({ usersApi }, use) => {
    const credentials = buildUser();
    const response = await usersApi.register(credentials);
    expect(response.status(), 'fixture: user registration must succeed').toBe(201);
    const body = await response.json();
    await use({ id: body.id, credentials });
  },

  authToken: async ({ usersApi, registeredUser }, use) => {
    const response = await usersApi.login(
      registeredUser.credentials.email,
      registeredUser.credentials.password,
    );
    expect(response.status(), 'fixture: login must succeed').toBe(200);
    const body = await response.json();
    await use(body.access_token as string);
  },

  inStockProduct: async ({ productsApi }, use) => {
    const product = await randomInStockProduct(productsApi);
    expect(product, 'fixture: catalog must contain an in-stock product').toBeDefined();
    await use(product as Product);
  },

  ecoProduct: async ({ productsApi }, use) => {
    const product = await randomInStockProduct(productsApi, (p) => p.is_eco_friendly);
    expect(product, 'fixture: catalog must contain an in-stock eco-friendly product').toBeDefined();
    await use(product as Product);
  },

  regularProduct: async ({ productsApi }, use) => {
    const product = await randomInStockProduct(productsApi, (p) => !p.is_eco_friendly);
    expect(product, 'fixture: catalog must contain an in-stock regular product').toBeDefined();
    await use(product as Product);
  },

  outOfStockProduct: async ({ productsApi }, use, testInfo) => {
    const product = await findProduct(productsApi, (p) => !p.in_stock);
    if (!product) testInfo.skip(true, 'No out-of-stock product exists in the catalog right now');
    await use(product as Product);
  },

  emptyCartId: async ({ cartsApi }, use) => {
    const response = await cartsApi.create();
    expect(response.status(), 'fixture: cart creation must succeed').toBe(201);
    await use((await response.json()).id as string);
  },

  cartWithProduct: async ({ cartsApi, emptyCartId, inStockProduct }, use) => {
    const response = await cartsApi.addItem(emptyCartId, inStockProduct.id, 1);
    expect(response.status(), 'fixture: adding the product must succeed').toBe(200);
    await use({ cartId: emptyCartId, product: inStockProduct });
  },

  billingAddress: async ({ invoicesApi }, use) => {
    const response = await invoicesApi.lookupPostcode('NL', '1012AB', '12');
    expect(response.status(), 'fixture: postcode lookup must succeed').toBe(200);
    const a = await response.json();
    await use({
      billing_street: `${a.street} ${a.house_number}`,
      billing_city: a.city,
      billing_state: a.state,
      billing_country: a.country,
      billing_postal_code: a.postcode,
    });
  },

  buildInvoice: async ({ billingAddress }, use) => {
    await use((cartId, overrides = {}) => ({
      ...billingAddress,
      payment_method: 'cash-on-delivery',
      payment_details: {},
      cart_id: cartId,
      ...overrides,
    }));
  },
});

export { expect };


