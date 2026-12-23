import { test, expect } from '../../src/fixtures/api.fixtures';
import { buildUser } from '../../src/data/userFactory';

test.describe('API - Registration', () => {
  test('registers a new user', { tag: ['@smoke', '@api', '@auth'] }, async ({ usersApi }) => {
    const user = buildUser();
    const response = await usersApi.register(user);

    expect(response.status()).toBe(201);
    const body = await response.json();
    expect(body).toMatchObject({
      id: expect.any(String),
      email: user.email,
      first_name: user.first_name,
      last_name: user.last_name,
    });
    // Security: the response must never echo the password back.
    expect(body).not.toHaveProperty('password');
  });

  test('rejects a duplicate email with 409', { tag: ['@regression', '@api', '@auth'] }, async ({ usersApi, registeredUser }) => {
    const response = await usersApi.register(registeredUser.credentials);

    expect(response.status()).toBe(409);
    expect(await response.json()).toHaveProperty('email');
  });

  test('rejects a weak password with 422 and explains every failed rule', { tag: ['@regression', '@api', '@auth'] }, async ({ usersApi }) => {
    const response = await usersApi.register(buildUser({ password: 'abc' }));

    expect(response.status()).toBe(422);
    const body = await response.json();
    expect(body.password.length).toBeGreaterThanOrEqual(3);
  });

  // One test, many bad inputs: a data-driven table instead of copy-paste.
  for (const missing of ['first_name', 'last_name', 'email', 'password'] as const) {
    test(`rejects registration when ${missing} is missing`, { tag: ['@regression', '@api', '@auth'] }, async ({ usersApi }) => {
      const user: Record<string, unknown> = { ...buildUser() };
      delete user[missing];

      const response = await usersApi.register(user);

      expect(response.status()).toBe(422);
      expect(await response.json()).toHaveProperty(missing);
    });
  }
});

test.describe('API - Login and session', () => {
  test('logs in with valid credentials and returns a bearer token', { tag: ['@smoke', '@api', '@auth'] }, async ({ usersApi, registeredUser }) => {
    const response = await usersApi.login(registeredUser.credentials.email, registeredUser.credentials.password);

    expect(response.status()).toBe(200);
    const body = await response.json();
    expect(body.access_token).toEqual(expect.any(String));
    expect(body.token_type.toLowerCase()).toBe('bearer');
    expect(body.expires_in).toBeGreaterThan(0);
  });

  test('rejects a wrong password with 401', { tag: ['@regression', '@api', '@auth'] }, async ({ usersApi, registeredUser }) => {
    const response = await usersApi.login(registeredUser.credentials.email, 'Wrong!Pass#123');

    expect(response.status()).toBe(401);
  });

  test('rejects an unknown user with 401', { tag: ['@regression', '@api', '@auth'] }, async ({ usersApi }) => {
    const response = await usersApi.login(buildUser().email, 'Wrong!Pass#123');

    expect(response.status()).toBe(401);
  });

  test('profile endpoint requires a token', { tag: ['@smoke', '@api', '@auth'] }, async ({ usersApi }) => {
    const response = await usersApi.me();

    expect(response.status()).toBe(401);
  });

  test('profile endpoint returns the logged-in user', { tag: ['@smoke', '@api', '@auth'] }, async ({ usersApi, registeredUser, authToken }) => {
    const response = await usersApi.me(authToken);

    expect(response.status()).toBe(200);
    const body = await response.json();
    expect(body.id).toBe(registeredUser.id);
    expect(body.email).toBe(registeredUser.credentials.email);
  });

  test('profile endpoint rejects a tampered token', { tag: ['@regression', '@api', '@auth'] }, async ({ usersApi, authToken }) => {
    const response = await usersApi.me(authToken + 'x');

    expect(response.status()).toBe(401);
  });
});
