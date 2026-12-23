# Toolshop Automation Framework

End-to-end test automation (Playwright + TypeScript) for the public practice app
[Practice Software Testing - Toolshop](https://practicesoftwaretesting.com)
(UI) and its REST API (`https://api.practicesoftwaretesting.com`).

## Strategy

Each rule is tested at the lowest layer that can prove it.

| Layer | Project | Tests | Share | Purpose |
|---|---|---|---|---|
| API | `api` | 68 | 75% | Rules, validation, auth, pricing, permissions |
| UI | `ui-chromium` | 21 | 23% | Screens, wizard, states (incl. mocked network) |
| E2E | `e2e` | 2 | 2% | Business journeys, real UI + real backend |

## Tags

- Tier (exactly one per test): `@smoke` (fast gate), `@regression`
- Dimension: `@api` `@ui` `@e2e`, feature tags (`@checkout`, `@cart`, `@catalog` ...), `@mocked`, `@pricing`
- State: `@known-defect` (uses `test.fail`, flips red when the bug is fixed), `@quarantine` (excluded from the gate)

## Commands

| Command | What it runs |
|---|---|
| `npm test` | Everything |
| `npm run test:api` / `test:ui` / `test:e2e` | One layer |
| `npm run smoke` | `@smoke` tier |
| `npm run regression` | Everything except `@quarantine` |
| `npm run quarantine` | Only quarantined tests |
| `npm run cross-browser` | `@smoke` on Chromium, Firefox, WebKit |
| `npm run typecheck` | TypeScript check |
| `npm run report` | Open the last HTML report |

Environment: `UI_URL`, `API_URL` (defaults: the public demo). `CI=true` switches on retries (2), 2 workers and blob + junit reporters.

## Structure

```
config/        environment settings
src/api/       thin API clients (one per resource)
src/data/      data factories and business-rule helpers (pricing)
src/fixtures/  api.fixtures.ts (data + clients), ui.fixtures.ts (pages + seeded sessions)
src/pages/     page objects (+ components/NavBar)
tests/api|ui|e2e/
.github/workflows/playwright.yml, Jenkinsfile
docs/build/    step-by-step build notes (Step-01 .. Step-10)
```

## Rules of the house

1. Tests create their own data; no test depends on another.
2. Seed state through the API, prove behaviour through the UI.
3. No `sleep`; wait on responses, locators or `expect`.
4. A business rule lives in one helper (e.g. `src/data/pricing.ts`).
5. Never hide a flaky test: find the cause, or quarantine it with an owner and a deadline.
6. Shared public demo app: keep load polite, do not delete data you did not create.
