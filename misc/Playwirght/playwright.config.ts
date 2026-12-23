import { defineConfig, devices } from '@playwright/test';
import { env } from './config/env';

// Cross-browser projects are opt-in (CROSS_BROWSER=1) so everyday runs stay fast
// and do not require Firefox/WebKit to be installed.
const crossBrowser = process.env.CROSS_BROWSER === '1';

// The Toolshop UI marks elements with data-test (not Playwright's default data-testid).
const uiUse = { baseURL: env.uiUrl, testIdAttribute: 'data-test' };

export default defineConfig({
  testDir: './tests',

  // Every test file's tests may run in parallel. Safe only because tests are independent.
  fullyParallel: true,
  // Fail the CI build if someone commits test.only.
  forbidOnly: env.isCI,
  // Retries only on CI: locally a failure should be loud, not hidden.
  retries: env.isCI ? 2 : 0,
  // CI machines are small; locally let Playwright pick (half the CPU cores).
  workers: env.isCI ? 2 : undefined,

  reporter: env.isCI
    ? [['blob'], ['junit', { outputFile: 'results/junit.xml' }], ['list']]
    : [['list'], ['html', { open: 'never' }]],

  // The apps under test are remote and shared; 5 s (the default) is too tight under parallel load.
  expect: { timeout: 10_000 },

  use: {
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    actionTimeout: 15_000,
    navigationTimeout: 30_000,
  },

  projects: [
    // API tests: no browser is launched. The API base URL and JSON header live in the
    // apiRequest fixture (src/fixtures/api.fixtures.ts) so UI tests can reuse them.
    {
      name: 'api',
      testDir: './tests/api',
    },

    // UI tests: baseURL is the website.
    {
      name: 'ui-chromium',
      testDir: './tests/ui',
      use: { ...devices['Desktop Chrome'], ...uiUse },
    },
    // E2E journeys: few, long, real browser + real backend, no seeded shortcuts for the
    // behaviour being proven. Chromium only (cross-browser runs the @smoke UI tests).
    {
      name: 'e2e',
      testDir: './tests/e2e',
      use: { ...devices['Desktop Chrome'], ...uiUse },
    },
    ...(crossBrowser
      ? [
          {
            name: 'ui-firefox',
            testDir: './tests/ui',
            use: { ...devices['Desktop Firefox'], ...uiUse },
          },
          {
            name: 'ui-webkit',
            testDir: './tests/ui',
            use: { ...devices['Desktop Safari'], ...uiUse },
          },
        ]
      : []),
  ],
});

