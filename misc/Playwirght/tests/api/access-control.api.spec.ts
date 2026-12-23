import { test, expect } from '../../src/fixtures/api.fixtures';

// Authorization matrix: who may call what. One table, one test per row and role.
// Observed against the live API (see docs): admin-only endpoints return 401 without a
// token and 403 for a normal customer.
const adminOnly = [
  { method: 'GET', path: '/users' },
  { method: 'GET', path: '/reports/total-sales-of-years' },
  { method: 'GET', path: '/reports/top10-purchased-products' },
];

test.describe('API - Access control', () => {
  for (const { method, path } of adminOnly) {
    test(`${method} ${path} rejects an anonymous caller with 401`, { tag: ['@smoke', '@api', '@security'] }, async ({ apiRequest }) => {
      const response = await apiRequest.fetch(path, { method });

      expect(response.status()).toBe(401);
    });

    test(`${method} ${path} rejects a customer with 403`, { tag: ['@regression', '@api', '@security'] }, async ({ apiRequest, authToken }) => {
      const response = await apiRequest.fetch(path, {
        method,
        headers: { Authorization: `Bearer ${authToken}` },
      });

      expect(response.status()).toBe(403);
    });
  }
});

