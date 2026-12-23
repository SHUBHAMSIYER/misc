# Step 1 — Discovery and Test Strategy (Toolshop)

Application under test: **Practice Software Testing - Toolshop v5**
- UI:  https://practicesoftwaretesting.com (Angular)
- API: https://api.practicesoftwaretesting.com (Laravel REST, Swagger at `/docs`)
- Licence: free to use hosted for practice; repo is view-only (no redistribution / public hosting).

How to use this in an interview: Toolshop is a **stand-in** for your real product. The numbers
(how many tests) will differ; the **percentages and the reasoning** are what transfer.

---

## 0. What we did in this step (the story, in order)

1. Started with the **Playground** app (playground.qatools.dev) and explored it with the Playwright MCP.
2. Found it has **no backend of its own** (Shop login and browsing made no API calls; the API page
   only calls third-party dummyjson / jsonplaceholder). A 70% API / 25% UI split is therefore not
   honestly possible there. A welcome-tour modal also blocked every click.
3. Looked for an app with **UI + its own API over the same data**. Chose **Toolshop** after
   verifying it live: real REST API, Swagger docs, UI driven by that API.
4. Checked the licence: free to use hosted for practice; code is view-only.
5. Deleted the playground build and reset config (study docs kept).
6. Read the Swagger spec, mapped the capabilities, and decided the split, data strategy, tags
   and execution tiers (below).

Lesson: **investigate the application before designing the suite.** The architecture decides the
split; the ratio is a result, not a target you impose.

---

## 1. Why this app suits the strategy

Verified by exploration:
- The UI is a thin client over a real REST API (UI called `/products`, `/brands`, `/categories/tree`,
  `/product-specs/names`, `/users/me` - the last returned 401 when anonymous).
- `GET /products?page=1` returned 50 products, 9 per page, 6 pages, with `in_stock`, category, brand.
- A Swagger spec exists, so the API contract is knowable without guessing.

This is the architecture most real products have: **UI -> API -> database**.

---

## 2. Capabilities map (from the Swagger spec)

| Domain | Endpoints (examples) | Typical business rules to test |
|--------|----------------------|--------------------------------|
| Auth / Users | `POST /users/register`, `POST /users/login`, `GET /users/me`, `POST /users/logout`, `POST /users/refresh`, `forgot-password`, `change-password`, `/users/{id}`, `/users/search` | Valid/invalid login, token required, validation of register fields, role access (customer vs admin) |
| Catalog | `GET /products`, `/products/{id}`, `/products/search`, `/products/{id}/related`, `/products/{id}/specs` | Pagination, filtering, sorting, search, stock flag, 404 for bad id |
| Brands / Categories | `/brands`, `/categories`, `/categories/tree`, `/search` | CRUD (admin), tree shape, search |
| Cart | `POST /carts`, `POST /carts/{id}` (add item), `GET/DELETE /carts/{id}`, `/carts/{id}/product/quantity`, `DELETE /carts/{id}/product/{pid}` | Add, update quantity, remove, totals, invalid product |
| Checkout / Orders | `POST /invoices`, `/invoices/guest`, `GET /invoices`, `/invoices/{id}`, status update, `/payment/check`, PDF download | Order creation, payment validation, status lifecycle |
| Favorites | `/favorites` | Add/remove/list |
| Messages | `/messages`, reply, status, attach file | Contact form, admin reply, file upload |
| Reports (admin) | `/reports/*` | Aggregations, admin-only access |
| Misc | `/postcode-lookup`, `/images` | External-lookup style behaviour |

Roles: anonymous, customer, admin. Each role has different allowed actions - a major source of
API tests (authorisation matrix).

---

## 3. The split, with reasoning (this is the part that transfers)

Principle: **test each rule at the lowest layer that can catch it.**

| Layer | Share | What belongs here | Why |
|-------|-------|-------------------|-----|
| **API** | ~70% | Validation rules, status codes, auth and role matrix, pagination/filter/sort/search logic, cart math, order lifecycle, negative cases, schema/contract | Milliseconds per test, no browser, precise failures, easy to parallelise |
| **UI** | ~25% | Per-screen behaviour that only a browser shows: forms and client validation messages, navigation, rendering of API results, cart and checkout screens, role-based menus | Proves the client wires the API correctly; UI state set up through the API so tests stay short |
| **E2E + other** | ~5% | 3-5 full journeys (register -> search -> cart -> checkout), cross-browser smoke, one accessibility / visual check | Slowest and most fragile; kept few on purpose |

Why not "all UI": a validation rule like "email is required" is **one API test (ms)** plus **one UI
test confirming the message is shown** - not 20 UI permutations.

Mapping to your own apps (answer template):
> "In my application the business rules live in the service layer, so most coverage belongs in
> API tests. UI tests confirm the screens call the API correctly and show results. I keep
> end-to-end journeys to a small number because they are the slowest and most flaky."

---

## 4. Test data strategy

- Public shared environment: **never depend on pre-existing users or orders**.
- Each test creates what it needs through the API (register user, login, create cart), using unique
  data (timestamp / random suffix).
- Reusable seeded read-only data (the 50 products) is fine for read tests, but assertions use
  properties (e.g. "all items match filter"), not hard-coded counts that may change.
- Auth: login once through the API, cache the token, inject into UI via `storageState`.

---

## 5. Tag taxonomy

Tier (when): `@smoke`, `@regression`, `@e2e`
Layer (what): `@api`, `@ui`
Feature: `@auth`, `@catalog`, `@cart`, `@checkout`, `@admin`
Health: `@quarantine`

Run examples: `--grep @smoke`, `--grep @api`, `--grep "@cart"`, `--grep-invert @quarantine`.

---

## 6. Execution plan (to be measured, not promised)

| Tier | Contents | Trigger | Target |
|------|----------|---------|--------|
| PR gate | `@smoke` API + UI | every pull request | < 5 min |
| API suite | all `@api` | every PR, parallel job | minutes |
| Regression | everything except `@quarantine`, sharded | nightly | fits within an hour via shards |
| Cross-browser | `@smoke` UI on Firefox + WebKit | nightly | measured |

---

## 7. Risks found / assumed (to verify in later steps)

- Shared public environment: data can change; rate limits are unknown - test with modest parallelism first.
- A "with bugs" variant exists (`with-bugs.practicesoftwaretesting.com`) - good for bug-triage practice later.
- UI flows (register, login, checkout) and exact auth payloads are **not yet explored**. Next step
  verifies them against the live app instead of assuming.

---

## 8. Build order

| Step | Output |
|------|--------|
| 1 | Discovery and strategy (this document) |
| 2 | Project skeleton: folders, config, env, tier scripts, API + UI projects |
| 3 | API foundation: client wrapper, auth helper, first `@smoke @api` tests |
| 4 | API depth: catalog, cart, orders, negative + role tests |
| 5 | UI foundation: POM, fixtures, API-seeded login via storageState |
| 6 | UI tests: catalog, cart, checkout |
| 7 | E2E journeys, tag pass |
| 8 | Parallel, retries, sharding, multi-browser: run and measure |
| 9 | CI (GitHub Actions + Jenkins variant) |
| 10 | Reporting, quarantine policy, final metrics |

---

## 9. Interview questions from this step

**Q1. How do you decide the API / UI split?**
By architecture and risk, not a fixed ratio. I first confirm where business rules live. If they are
in a service layer with an API, most tests go there (about 70%), UI tests confirm screens call the
API and show results (about 25%), and a few E2E journeys remain (about 5%). I test each rule at the
lowest layer that can catch it.

**Q2. What did you do before writing any automation?**
Explored the app (UI, network traffic, API docs) to find what exists, how the UI talks to the
backend, roles, risks and test-data constraints, then wrote a strategy.

**Q3. What if the app has no backend API to test?**
Then the honest split is different: UI tests with mocked network (`page.route`) for states that are
hard to trigger, contract tests on any external APIs, and few E2E. I would not force a 70% API
share. (This is what we found on the Playground app.)

**Q4. How do you handle test data on a shared environment?**
Each test creates its own data through the API with unique values, and never depends on existing
users or orders. Read-only seed data is asserted by property, not by hard-coded counts.

**Q5. Why keep E2E tests to about 5%?**
They are the slowest, least precise and most flaky. They prove the pieces work together; the
detailed rules are covered cheaper at the API layer.

**Q6. How do the tags help execution?**
Tier tags (`@smoke`, `@regression`, `@e2e`) decide when a test runs; layer and feature tags
(`@api`, `@ui`, `@cart`) decide what is selected. Example: PR gate runs `--grep @smoke`, nightly
runs everything except `@quarantine`.

**Q7. How does this map to your current project?**
Same percentages: most coverage on API/service-level tests, UI tests for screen behaviour,
a small E2E set. Absolute numbers differ; the reasoning is identical.
