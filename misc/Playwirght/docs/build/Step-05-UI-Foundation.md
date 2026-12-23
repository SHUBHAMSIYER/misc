# Step 5 — UI Foundation: Page Objects, Fixtures and API-Seeded Sessions

Goal: build the UI layer so that UI tests are short, stable, and **prepared through the API**
instead of clicking through screens. Exploration first, as always.

---

## 1. What exploration found

I opened the login page with Playwright MCP, then ran a throwaway script
(`.agent-scripts/explore-toolshop-ui.mjs`) that walked login -> account -> catalog -> product ->
checkout with an API-created user and listed the test attributes on every page.

| Finding | Consequence |
|---------|-------------|
| The UI marks elements with **`data-test`**, not Playwright's default `data-testid` | Config must set `testIdAttribute: 'data-test'` or every `getByTestId` returns nothing |
| After login the token is in **`localStorage['auth-token']`** | A user can be signed in by writing that key: no login screen needed |
| The login form rendered **after** the first snapshot (Angular renders asynchronously) | Never read the DOM immediately; rely on auto-waiting and web-first assertions |
| Checkout is a **single-page wizard**: `proceed-1` (cart) -> `proceed-2` (sign-in) -> `proceed-3` (billing: country, postal_code, house_number, street, city, state) -> `payment-method` -> `finish` | Page object for checkout is one class with step methods (Step 6) |
| Header menu: `nav-menu` opens a dropdown containing `nav-sign-out` | Sign-out needs two clicks |
| A Cloudflare cookie (`cf_clearance`) is present | Site has bot protection; keep parallelism modest |

---

## 2. Design

```
src/pages/components/NavBar.ts   header shared by all pages (component object)
src/pages/LoginPage.ts           open(), login(email, password)
src/pages/AccountPage.ts         open(), title
src/pages/CatalogPage.ts         open(), search(term), openFirstProduct(), prices()
src/pages/ProductPage.ts         open(id), addToCart(qty)
src/fixtures/ui.fixtures.ts      page-object fixtures + signedInPage
tests/ui/auth.ui.spec.ts         5 tests
tests/ui/catalog.ui.spec.ts      5 tests
```

### Page Object rules used
1. A page object exposes **intent** (`login(...)`, `addToCart(2)`), not selectors.
2. Locators are created once in the constructor and reused.
3. **No assertions inside page objects**: tests assert. (Page objects return locators so tests can use web-first assertions.)
4. Shared UI (header) is a **component object** composed into pages, not copied.
5. Locator priority: `getByTestId` here because the app provides stable `data-test` hooks; role/label/text would be the choice otherwise.

### The key fixture: API-seeded session

```ts
signedInPage: async ({ page, context, authToken }, use) => {
  await context.addInitScript((token) => {
    if (!sessionStorage.getItem('test-session-seeded')) {
      localStorage.setItem('auth-token', token);
      sessionStorage.setItem('test-session-seeded', '1');
    }
  }, authToken);
  await use(page);
}
```

Flow: fixture `registeredUser` (API) -> `authToken` (API login) -> token written into the browser
before the app loads -> the test starts already signed in.

UI fixtures **extend the API fixtures**, so a UI test can also ask for `inStockProduct`,
`cartWithProduct`, `registeredUser`, etc.

### Dedicated `apiRequest` fixture (refactor made in this step)
In a UI project Playwright's built-in `request` points at the **website**, but setup calls need the
**API**. A fixture `apiRequest` now always targets the API (base URL + `Accept: application/json`),
and every API wrapper uses it. The API project config no longer carries that logic. After the
refactor the whole API suite was re-run: 66/66 passed.

---

## 3. Problems found while building (and fixes)

1. **Sign-out test failed: user stayed on `/account`.** My own fixture was the cause. An init script
   runs before every document load, so after sign-out cleared the token, the next load wrote it
   back. Fix: seed only once per tab using a `sessionStorage` flag, which survives sign-out.
   Lesson: a test helper can silently fight the behaviour under test; when a result contradicts the
   product's expected behaviour, suspect the helper first.
2. **Search results can be stale.** Asserting right after clicking search can read the old list.
   Fix: `expect.poll(...)` until every visible name matches, rather than a one-time read.
3. **Environment**: the sandbox browser cache path changed between sessions, so Chromium had to be
   reinstalled (`npx playwright install chromium`). A fresh machine or CI needs that step too.

---

## 4. Tests built (10 UI tests)

| Area | Tests |
|------|-------|
| Auth | sign in through the form; already signed in via API seeding; visitor redirected to login; sign out; wrong password rejected |
| Catalog / product | list shows names and prices; search narrows results; open product detail; UI shows the same product as the API; add to cart updates the cart badge |

The "UI shows the same product the API returns" test is a **cross-layer consistency check**: the
API is the source of truth for expected values, the UI is what is verified.

---

## 5. Results (measured)

| Run | Result |
|-----|--------|
| UI suite, once | **10 passed in 17.5 s** |
| UI suite, `--repeat-each=3`, 4 workers (30 runs) | **30 passed in 1.0 min**, zero failures or flaky retries |
| API suite after the refactor | 66 passed in 31.3 s |
| `@smoke` across API + UI | **19 passed in 22.4 s** |
| Login through the form (5 runs) | 5.2 to 6.7 s, average about **5.7 s** |
| API-seeded session (5 runs) | 3.9 to 4.8 s, average about **4.3 s** |

Honest reading of the last two rows: both tests spend about 2 s registering a user through the
API, so the saving from skipping the login screen is only about **1.4 s per test (about 25%)**.
That is modest here because the login screen is fast. The bigger reasons to seed the session are:
- tests no longer **fail because the login screen changed** (decoupling),
- the cost grows with multi-step logins (MFA, SSO, slow screens),
- the same technique works for any state the API can create (carts, orders).

I would not claim "10x faster" in an interview; I would claim "faster and decoupled" and show the numbers.

---

## 6. Interview questions from this step

**Q1. How do you avoid logging in through the UI in every test?**
I create the user and token through the API, then place the token where the app stores its session
(here `localStorage`) before the page loads, using a context init script or `storageState`. One
dedicated test still covers the real login form.

**Q2. What is `storageState` and when do you use it?**
A saved snapshot of cookies and localStorage that a new browser context can start from. Use it to
share a login across tests. I used a per-test init script instead because each test has its own
user and tokens expire in 5 minutes.

**Q3. Explain your Page Object conventions.**
Intent-named methods, locators defined once, no assertions inside page objects, shared UI as
component objects, and page objects provided through fixtures so tests never call `new`.

**Q4. The app uses `data-test`, not `data-testid`. What do you do?**
Set `testIdAttribute: 'data-test'` in the config so `getByTestId` works everywhere.

**Q5. Why did your sign-out test fail and how did you find the cause?**
The page stayed on `/account`. I reasoned that sign-out clears the token, so something must be
restoring it: my init script re-ran on each document load. I added a once-per-tab guard.

**Q6. How do you assert on content that loads asynchronously or is re-rendered?**
Web-first assertions that retry, and `expect.poll` for conditions over collections, instead of
reading the DOM once.

**Q7. How do you keep UI and API in sync?**
The API provides the expected data (e.g. a product's name and price); the UI test verifies the page
shows it. This catches binding bugs without hard-coded values.

**Q8. What do you test through the UI versus the API?**
API for rules and validation (fast, precise); UI for what only a browser shows: rendering,
navigation, redirects, session behaviour, and that screens call the API correctly.

**Q9. How did you prove the UI tests are not flaky?**
Repeated the suite with `--repeat-each=3` on 4 workers: 30 runs, no failures and no retries.

**Q10. What benefit did API-seeded login give you, honestly?**
About 25% less time per test here, plus decoupling from the login screen. The time saving is small
because registration still costs about 2 s; the main value is stability and reusability.
