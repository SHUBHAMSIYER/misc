# Stage 2, Part 4 — Playwright from Zero: Assertions, Test Structure, Hooks, Fixtures (first look) and CI

**Audience:** Someone who knows nothing about Playwright. TypeScript Lessons 1.1 to 1.8 are assumed. **TypeScript Lessons 1.9 to 1.16 are still pending.** Custom fixtures (`base.extend<...>`) need classes, generics and modules, so they are taught in Stage 3.

| Lesson | Topic |
|--------|-------|
| 2.6 | Assertions: web-first vs generic, every common matcher, soft assertions, polling |
| 2.7 | Test structure, `describe`, hooks, built-in fixtures, steps, annotations, tags, serial and parallel |
| Appendix A | CI/CD: Jenkins with Squash, and GitHub Actions for smoke on pull request and push |
| Appendix B | The JUnit report format explained |
| Appendix C | Selenium vs Playwright: preview (the full comparison is in Stage 5) |

---

# Lesson 2.6 — Assertions

An **assertion** is a check that something is true. If it isn't, the test fails. Without assertions, a test only *does things*. With them, it *verifies behaviour*. A test with no assertion can pass while the app is completely broken.

## 2.6.1 The basic shape

```typescript
import { test, expect } from '@playwright/test';

await expect(locator).toBeVisible();
await expect(page).toHaveURL(/cart/);
expect(value).toBe(3);
```

`expect(something)` creates an **expectation**. A **matcher** such as `.toBeVisible()` or `.toBe(3)` states what you expect. If the matcher fails, the test fails with a clear message.

## 2.6.2 Two families: web-first vs generic

This is the most important distinction in the lesson, and it ties back to Lesson 2.5.

| | Web-first (retrying) | Generic (non-retrying) |
|---|---|---|
| Used on | A **locator** or a **page** | A plain **value** (string, number, array...) |
| Behaviour | **Retries** until it passes or the expect timeout (5 s) runs out | Checks **once**, immediately |
| `await`? | **Yes** | No |
| Example | `await expect(locator).toHaveText('Saved')` | `expect(count).toBe(3)` |

**Web-first assertions:**

```typescript
await expect(page.getByText('Saved')).toBeVisible();
```

Playwright re-reads the page repeatedly (every few hundred milliseconds) until the condition is true or 5 seconds pass. This tolerates the page being slightly slow. It's the auto-waiting from Lesson 2.5, applied to assertions.

**Generic assertions:**

```typescript
const items = ['a', 'b', 'c'];
expect(items).toHaveLength(3);
expect(items).toContain('b');
expect(2 + 2).toBe(4);
```

These check a value you **already have**. No browser is involved, so there's nothing to wait for, and no `await`.

**The mistake that causes flaky tests:**

```typescript
// Generic assertion on a value read from the page: reads once, no retry
const text = await page.getByTestId('status').textContent();
expect(text).toBe('Saved');

// Web-first: retries
await expect(page.getByTestId('status')).toHaveText('Saved');
```

**Rule:** if the value comes from the page, use a web-first assertion on the locator. Don't pull the value out first.

## 2.6.3 Web-first matchers on locators

**Visibility and state**

| Matcher | Passes when |
|---|---|
| `toBeVisible()` | Element is visible |
| `toBeHidden()` | Not visible, or not in the DOM |
| `toBeAttached()` | Present in the DOM (even if hidden) |
| `toBeEnabled()` / `toBeDisabled()` | Enabled / disabled |
| `toBeEditable()` | Can be typed into |
| `toBeChecked()` | Checkbox or radio is ticked (`{ checked: false }` for unticked) |
| `toBeFocused()` | Has keyboard focus |
| `toBeEmpty()` | Has no text or child content |
| `toBeInViewport()` | Is within the visible screen area |

**Text and content**

| Matcher | Passes when |
|---|---|
| `toHaveText('Saved')` | Text matches (full, after trimming). Regex allowed |
| `toContainText('Sav')` | Text **contains** this |
| `toHaveValue('abc')` | An input's value matches |
| `toHaveValues([...])` | A multi-select's values |
| `toHaveText([...])` | A **list** of elements have these texts, in order |

**Attributes and styling**

| Matcher | Passes when |
|---|---|
| `toHaveAttribute('href', '/shop')` | Attribute matches |
| `toHaveClass(/active/)` | Class attribute matches |
| `toHaveCSS('color', 'rgb(0, 0, 0)')` | A computed CSS property matches |
| `toHaveId('main')` | The id matches |

**Counting**

```typescript
await expect(page.getByRole('listitem')).toHaveCount(5);
await expect(page.getByText('Error')).toHaveCount(0);   // none exist
```

**`toHaveText` vs `toContainText`**

```typescript
// Element text: "Order #1234 confirmed"
await expect(el).toHaveText('Order #1234 confirmed');   // exact (whole text)
await expect(el).toContainText('#1234');                // contains
await expect(el).toHaveText(/Order #\d+ confirmed/);    // regex
```

Prefer `toContainText` when only part of the text matters, such as wording that changes or dynamic parts like dates.

## 2.6.4 Web-first matchers on the page

```typescript
await expect(page).toHaveURL('https://playground.qatools.dev/shop');
await expect(page).toHaveURL(/shop/);          // regex
await expect(page).toHaveTitle(/Playground/);
```

With a `baseURL` configured, relative paths also work for `toHaveURL('/shop')`. Prefer a regex or a relative path, to avoid hard-coding the whole address.

## 2.6.5 Generic matchers (on plain values)

| Matcher | Meaning |
|---|---|
| `toBe(x)` | Same value (`Object.is`). For primitives |
| `toEqual(x)` | **Deep** equality for objects and arrays |
| `toStrictEqual(x)` | Like `toEqual`, stricter about `undefined` and types |
| `toBeTruthy()` / `toBeFalsy()` | Truthy / falsy (Lesson 1.4) |
| `toBeNull()` / `toBeUndefined()` / `toBeDefined()` | Exactly null / undefined / not undefined |
| `toContain(x)` | Array contains an item, or string contains text |
| `toHaveLength(n)` | Array or string length |
| `toBeGreaterThan(n)` / `toBeLessThanOrEqual(n)` | Numeric comparison |
| `toBeCloseTo(0.3, 2)` | Floating-point near-equality |
| `toMatch(/regex/)` | String matches a pattern |
| `toHaveProperty('a.b', 1)` | Object has a property |
| `toThrow()` | A function throws |

**`toBe` vs `toEqual`:**

```typescript
expect({ a: 1 }).toBe({ a: 1 });      // FAILS: two different objects in memory
expect({ a: 1 }).toEqual({ a: 1 });   // passes: same content
expect(5).toBe(5);                    // passes: primitives compare by value
```

`toBe` checks that it's the *same value* (for objects, the same object in memory). `toEqual` compares *contents*. A classic interview question.

## 2.6.6 Negation with `.not`

```typescript
await expect(page.getByText('Error')).not.toBeVisible();
await expect(page).not.toHaveURL(/login/);
expect(value).not.toBe(0);
```

For web-first assertions, `.not` also **retries**: it waits until the condition becomes false. For "should not exist" there are cleaner choices:

```typescript
await expect(locator).toBeHidden();         // waits until it's gone or hidden
await expect(locator).toHaveCount(0);       // waits until none exist
```

## 2.6.7 Custom messages and timeouts

```typescript
await expect(locator, 'Cart badge should show 1 item').toHaveText('1');
await expect(locator).toBeVisible({ timeout: 10_000 });   // this assertion only
```

A custom message in the second position of `expect(...)` appears in the failure output. Change the default for the whole project in the config:

```typescript
export default defineConfig({
  expect: { timeout: 10_000 },
});
```

## 2.6.8 Soft assertions

A normal assertion **stops the test** at the first failure. A **soft assertion** records the failure and **continues**, then fails the test at the end:

```typescript
await expect.soft(page.getByTestId('title')).toHaveText('Shop');
await expect.soft(page.getByTestId('count')).toHaveText('5');
await expect.soft(page.getByTestId('banner')).toBeVisible();
// all three are checked; the test reports every failure at the end
```

Use soft assertions when checking many **independent** things on one page, such as a form's field values, and you want to see all problems in one run. Don't use them for steps that later steps depend on.

## 2.6.9 Polling and custom retrying: `expect.poll` and `toPass`

For conditions that aren't a locator property, such as an API status or a computed value:

```typescript
// Re-run the function until its result matches
await expect.poll(async () => {
  const res = await page.request.get('/api/job/1');
  return (await res.json()).status;
}, { timeout: 20_000, intervals: [500, 1000, 2000] }).toBe('done');
```

```typescript
// Re-run a whole block of assertions until they all pass
await expect(async () => {
  const count = await page.getByRole('row').count();
  expect(count).toBeGreaterThan(2);
}).toPass({ timeout: 10_000 });
```

`expect.poll` repeats a function and checks its result. `toPass` repeats a block that contains assertions. Both are Playwright's equivalent of Selenium's fluent wait (Lesson 2.5), and they're far better than fixed sleeps.

## 2.6.10 Snapshot assertions (a brief look)

```typescript
await expect(page).toHaveScreenshot('home.png');                // visual comparison
await expect(page.getByRole('main')).toMatchAriaSnapshot(`      // accessibility tree
  - heading "Shop" [level=1]
`);
```

- **`toHaveScreenshot`** compares a screenshot against a stored baseline image. Good for visual regression, but sensitive to fonts, OS and rendering. Teams usually run it in a fixed environment (such as a Docker image).
- **`toMatchAriaSnapshot`** checks the structure of the accessibility tree and ignores styling, so it's more stable.
- The first run creates the baseline. Update it with `npx playwright test --update-snapshots`.

## 2.6.11 What to assert: designing good assertions

A test should check **outcomes the user cares about**, not implementation details.

| Weak | Better |
|---|---|
| Only checking that a click didn't throw | Check the result: toast, new row, changed text, URL |
| Asserting a CSS class like `btn-primary` | Assert visible text, state or role |
| Checking `count > 0` | Check the expected count or specific content |
| One giant test with 30 assertions | Focused tests, each with a clear purpose |
| `expect(true).toBe(true)` | Never. It tests nothing |

**One logical check per test** is a good aim, but a few related assertions are fine, such as verifying an order's number, total and status together.

**The "assert after action" rule from Lesson 2.5:**

```typescript
await page.getByRole('button', { name: 'Add to cart' }).click();
await expect(page.getByTestId('cart-count')).toHaveText('1');   // verifies AND waits
```

## 2.6.12 Assertions in your project

In `tests/playground/home.spec.ts`:

```typescript
await expect(page.getByRole('heading', { name: /practise test automation/i })).toBeVisible();
```

- `page.getByRole(...)` builds a locator (no `await`).
- `expect(locator)` creates a web-first expectation.
- `.toBeVisible()` retries until visible or 5 s.
- The leading `await` makes the test wait for that retrying to finish.

## 2.6.13 Common mistakes

| Mistake | Problem | Fix |
|---|---|---|
| Missing `await` on a web-first assertion | Test may pass without checking | Always `await expect(locator)...` |
| `await` on a generic assertion | Harmless but pointless, and misleading | Plain `expect(value).toBe(...)` |
| Reading text then `expect(text)` | No retry, flaky | `expect(locator).toHaveText()` |
| `isVisible()` as an assertion | Doesn't wait | `expect(locator).toBeVisible()` |
| `toBe` on objects or arrays | Fails (different references) | `toEqual` |
| `toHaveText` when only part matters | Brittle on changing text | `toContainText` or a regex |
| `.not.toBeVisible()` for "doesn't exist" | Passes for hidden elements too | `toHaveCount(0)` if it must be absent |
| Too many soft assertions | Hides dependent failures | Use hard assertions for gating steps |
| Asserting nothing | Test passes while the app is broken | Always assert an outcome |

## Lesson 2.6 — Q&A with answers

**1. What is an assertion?**
A check that something is true, which fails the test if not. It's what turns a script into a test.

**2. What is the difference between web-first and generic assertions?**
Web-first assertions (`expect(locator)` or `expect(page)`) retry until they pass or time out, and need `await`. Generic assertions (`expect(value)`) check a plain value once, and don't need `await`.

**3. Why does `expect(await locator.textContent()).toBe('X')` cause flaky tests?**
It reads the text once and compares once, with no retry. If the page hasn't updated yet it fails. Use `await expect(locator).toHaveText('X')`.

**4. What is the default timeout for an assertion, and how do you change it?**
5 seconds. Change it per assertion (`{ timeout: 10_000 }`) or globally with `expect: { timeout }` in the config.

**5. What is the difference between `toHaveText` and `toContainText`?**
`toHaveText` matches the whole text (or a regex). `toContainText` passes if the text includes the given part.

**6. What is the difference between `toBe` and `toEqual`?**
`toBe` checks identity (same value, or the same object in memory). `toEqual` does a deep comparison of contents. Use `toEqual` for objects and arrays.

**7. How do you assert that an element does not exist?**
`await expect(locator).toHaveCount(0)`. `toBeHidden()` also passes if the element exists but is hidden.

**8. Does `.not` retry in web-first assertions?**
Yes. `await expect(locator).not.toBeVisible()` waits until the element stops being visible or the timeout is reached.

**9. What is a soft assertion, and when would you use it?**
`expect.soft` records a failure and lets the test continue, failing it at the end. Use it for many independent checks on one page, so you see every problem in one run. Don't use it where later steps depend on the result.

**10. What does `expect.poll` do?**
It repeatedly runs a function and checks its result with a matcher until it passes or times out. Use it for values that aren't locator properties, like an API status.

**11. What is `toPass` used for?**
It re-runs a block of code containing assertions until they all pass or time out. It's useful for custom conditions with several steps.

**12. How do you add a message to an assertion?**
`expect(locator, 'message here').toBeVisible()`. The message appears in the failure output.

**13. What are snapshot assertions?**
Checks against a stored baseline: `toHaveScreenshot` for visual comparison, and `toMatchAriaSnapshot` for the accessibility tree structure. The first run creates the baseline, and `--update-snapshots` refreshes it.

**14. What should a good assertion check?**
An outcome the user cares about (visible text, state, URL, a created row), not internal details like CSS class names.

**15. Why must you `await` web-first assertions?**
They return a Promise that resolves when the retrying finishes. Without `await`, the test moves on and may end before the check runs, passing without verifying anything.

## Lesson 2.6 — Practice

1. For each, say whether it's web-first or generic, and whether it needs `await`: `expect(page).toHaveURL('/cart')`, `expect(names).toContain('Bob')`, `expect(locator).toHaveCount(3)`, `expect(total).toBeGreaterThan(0)`.
2. Rewrite as a web-first assertion:
   ```typescript
   const price = await page.getByTestId('price').textContent();
   expect(price).toBe('$10.00');
   ```
3. Choose between `toHaveText` and `toContainText` for "Welcome, Alice! You have 3 new messages" when you only care about "Welcome, Alice".
4. Why does `expect({ id: 1 }).toBe({ id: 1 })` fail? Fix it.
5. Write assertions for: the cart has exactly 2 rows; the "Pay" button is disabled; the URL contains `/checkout`; the page title contains "Shop".
6. A page shows a spinner and then a results table. Write the assertions so the test waits for the spinner to disappear and then checks there are 10 rows.
7. You want to check five independent fields on a profile page and see all failures at once. Which assertion style, and why?
8. Explain the danger of writing `expect(locator).toBeVisible();` without `await`.

**Suggested answers**

1. Web-first, needs `await`; generic, no `await`; web-first, needs `await`; generic, no `await`.
2. `await expect(page.getByTestId('price')).toHaveText('$10.00');`
3. `toContainText('Welcome, Alice')`, because only part of the text matters.
4. `toBe` compares object identity, and these are two different objects. Use `toEqual({ id: 1 })`.
5.
```typescript
await expect(page.getByRole('row')).toHaveCount(2);   // adjust the locator to the real rows
await expect(page.getByRole('button', { name: 'Pay' })).toBeDisabled();
await expect(page).toHaveURL(/\/checkout/);
await expect(page).toHaveTitle(/Shop/);
```
6.
```typescript
await expect(page.getByTestId('spinner')).toBeHidden();
await expect(page.getByTestId('result-row')).toHaveCount(10);
```
7. Soft assertions (`expect.soft`), because the checks are independent and you want every failure reported in one run.
8. The assertion starts but nobody waits for it. The test may finish and pass without the check ever completing, so it verifies nothing.

---

# Lesson 2.7 — Test structure, hooks and built-in fixtures

## 2.7.1 One test, many tests, grouped tests

```typescript
import { test, expect } from '@playwright/test';

test.describe('Shop page', () => {
  test('shows the product list', async ({ page }) => {
    await page.goto('/shop');
    await expect(page.getByTestId('product-card').first()).toBeVisible();
  });

  test('can search for a product', async ({ page }) => {
    await page.goto('/shop');
    await page.getByRole('searchbox').fill('backpack');
    await expect(page.getByTestId('product-card')).toHaveCount(1);
  });
});
```

- `test.describe(title, callback)` **groups** tests. The title appears in reports as a prefix.
- Groups can be nested.
- Grouping is for **organisation and shared setup**. It doesn't change isolation: **each test is still independent** with its own page.

## 2.7.2 What a test is, really

```typescript
test('title', async ({ page }) => { ... });
```

| Part | Meaning |
|---|---|
| `test` | The function that registers a test |
| `'title'` | Name in the reports. Also what `-g` matches |
| `async ({ page }) => {...}` | The test body. Playwright calls it and hands in **fixtures** |

## 2.7.3 What a fixture is (first look)

A **fixture** is something Playwright **sets up for your test, hands to you, and cleans up afterwards**. You *ask* for what you need by naming it in the destructured parameter:

```typescript
test('example', async ({ page, context, request }) => { ... });
```

Remember the destructuring from Lesson 1.6: Playwright passes **one object**, and `{ page, context, request }` pulls out the properties you want. **Only the fixtures you name are created.**

| Fixture | What you get | Lifetime |
|---|---|---|
| `page` | A fresh tab, in a fresh context | Per test |
| `context` | The isolated browser session that `page` lives in (cookies, storage) | Per test |
| `browser` | The browser process | Shared across tests in a worker |
| `browserName` | `'chromium'`, `'firefox'` or `'webkit'` | The project's browser |
| `request` | An API client for making HTTP calls (Stage 5 covers API testing) | Per test |

Why it matters:
- **Isolation:** each test gets a new `page` and `context`, so no leaked cookies or state.
- **Setup and cleanup are automatic:** the context and page are created before your test and closed after it, even if the test fails.
- **Lazy setup:** only requested fixtures run.

Custom fixtures (your own `homePage`, for example) are made in **Stage 3** with the same idea: *"set something up, hand it to the test, clean it up after."*

## 2.7.4 Hooks: code that runs around tests

| Hook | Runs | Typical use |
|---|---|---|
| `test.beforeEach` | Before **each** test in the scope | Open the page, log in, set up data |
| `test.afterEach` | After **each** test | Clean up, take extra info on failure |
| `test.beforeAll` | **Once** before all tests in the scope | Expensive one-time setup |
| `test.afterAll` | **Once** after all tests in the scope | One-time cleanup |

```typescript
test.describe('Shop page', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/shop');          // runs before every test below
  });

  test('shows the product list', async ({ page }) => {
    await expect(page.getByTestId('product-card').first()).toBeVisible();
  });

  test('can search for a product', async ({ page }) => {
    await page.getByRole('searchbox').fill('backpack');
    await expect(page.getByTestId('product-card')).toHaveCount(1);
  });
});
```

`beforeEach` removes the repeated `goto`. Each test still gets its own fresh `page`, and the hook receives that same page.

**Hook details interviewers like:**

- **`beforeEach` and `afterEach` get fixtures** (`{ page }`), because they run per test.
- **`beforeAll` and `afterAll`** run once per **worker** (a process). They **can't use `page`**, because there's no single per-test page, though they can use `browser`. With parallel workers, `beforeAll` may run once per worker, not once overall.
- Hooks apply to tests in the **same file or describe block** where they're declared. Put one at the top of the file and it covers the whole file.
- If `beforeEach` **fails**, the test fails, and `afterEach` still runs.
- **Prefer `beforeEach` over `beforeAll`** for test independence. Shared state set in `beforeAll` is the classic source of order-dependent, flaky tests.

**A better alternative: fixtures.** Hooks work, but they're repeated per file and aren't type-aware. **Fixtures** do the same job more cleanly and can be reused across the whole project. That's why serious frameworks lean on fixtures (Stage 3).

## 2.7.5 Test steps: readable reports

```typescript
test('checkout flow', async ({ page }) => {
  await test.step('Add item to cart', async () => {
    await page.goto('/shop');
    await page.getByRole('button', { name: 'Add to cart' }).first().click();
  });

  await test.step('Pay', async () => {
    await page.getByRole('link', { name: /cart/i }).click();
    await page.getByRole('button', { name: 'Pay' }).click();
  });
});
```

`test.step(title, async () => {...})` groups actions under a named step in the HTML report and trace. A failure shows *which step* failed. Note the `await` on `test.step`, and inside it.

## 2.7.6 Skipping, focusing and expected failures

```typescript
test.skip('not ready yet', async ({ page }) => { ... });        // skipped always
test.skip(browserName === 'webkit', 'Not supported on Safari'); // conditional (inside the test)
test.only('debug this one', async ({ page }) => { ... });       // run only this
test.fixme('known bug', async ({ page }) => { ... });           // skipped, marked "to fix"
test.fail('expected to fail', async ({ page }) => { ... });     // passes only if it FAILS
```

| Annotation | Meaning |
|---|---|
| `skip` | Don't run. Use for unsupported conditions |
| `fixme` | Don't run, because of a known bug |
| `fail` | Run, expecting a failure. Alerts you if it starts passing |
| `slow` | Triples the test timeout |
| `only` | Run just this one (blocked on CI by `forbidOnly`) |

`test.only` is why your config has `forbidOnly: !!process.env.CI`: it stops an accidental `.only` from hiding the rest of the tests on CI.

## 2.7.7 Tags: running a subset

```typescript
test('login works @smoke', async ({ page }) => { ... });

test('full checkout', { tag: ['@regression', '@checkout'] }, async ({ page }) => { ... });
```

```text
npx playwright test --grep @smoke
npx playwright test --grep-invert @slow
```

Tags let you build suites, such as a fast **smoke** set on every commit and the full **regression** set nightly.

## 2.7.8 Serial and parallel modes

By default, tests in a file run in order within a worker, and different files run in parallel. Your config sets `fullyParallel: true`, so even tests in one file run in parallel.

```typescript
test.describe.configure({ mode: 'parallel' });   // tests in this describe run in parallel
test.describe.configure({ mode: 'serial' });     // tests run in order, and one failure skips the rest
```

**Serial mode** is for a genuine chain of dependent tests (create, edit, delete a record). If one fails, the rest are skipped. It's a **last resort**: dependent tests are slower, harder to debug and can't run in parallel. Prefer independent tests that create their own data.

## 2.7.9 Test independence: the golden rule

Each test should set up what it needs, not depend on another test having run, and not leave behind data that breaks another test.

```typescript
// BAD: test 2 depends on test 1
test('create user', ...);
test('edit the user created above', ...);

// GOOD: each test creates its own data
test('edit user', async ({ page }) => {
  // arrange: create a user (via API or UI) inside this test or a fixture
  // act: edit
  // assert
});
```

## 2.7.10 The shape of a good test: Arrange, Act, Assert

```typescript
test('adds an item to the cart', async ({ page }) => {
  // Arrange
  await page.goto('/shop');

  // Act
  await page.getByRole('button', { name: 'Add to cart' }).first().click();

  // Assert
  await expect(page.getByTestId('cart-count')).toHaveText('1');
});
```

## 2.7.11 Naming and organising tests

- **File:** by feature or page, such as `cart.spec.ts` or `login.spec.ts`.
- **`describe`:** the feature or screen.
- **`test` title:** the *behaviour*, written so a failure reads clearly: `'shows an error for a wrong password'`, not `'test 1'`.
- Mirror the app's structure in folders: `tests/playground/...`.

## 2.7.12 Your project's test, read fully

```typescript
test('shows the heading', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('heading', { name: /practise test automation/i })).toBeVisible();
});
```

`test` registers it, `{ page }` is a built-in fixture, `goto` is an action with auto-wait, and the web-first `expect` checks the outcome.

## 2.7.13 Common mistakes

| Mistake | Problem | Fix |
|---|---|---|
| Tests that depend on each other's order | Break in parallel runs | Make each test self-contained |
| Heavy setup in `beforeAll` shared by tests | Order-dependent flakiness | `beforeEach` or a fixture |
| Using `page` in `beforeAll` | Not available | Use `beforeEach`, or create a page from `browser` |
| Forgetting `await` on `test.step` | Steps run out of sync | `await test.step(...)` |
| Leaving `test.only` committed | Hides the other tests | `forbidOnly` on CI, review |
| Vague titles like `'test 1'` | Useless failure reports | Describe the behaviour |
| Overusing `serial` | Slow, fragile | Independent tests |
| Over-large tests | Hard to debug | One behaviour per test |

## Lesson 2.7 — Q&A with answers

**1. What does `test.describe` do?**
It groups related tests under a title for organisation and shared hooks. It doesn't change isolation: each test still gets a fresh page.

**2. What is a fixture?**
Something Playwright sets up for a test, passes in, and cleans up afterwards. You request fixtures by naming them in the test's destructured parameter, such as `{ page, request }`.

**3. Name the built-in fixtures and their lifetime.**
`page`, `context` and `request` are per test. `browser` is shared within a worker. `browserName` is the project's browser.

**4. Why does only `{ page }` in the test parameter create just the page?**
Fixtures are lazy: only the ones you ask for are set up.

**5. Name the four hooks and when each runs.**
`beforeEach` before each test, `afterEach` after each, `beforeAll` once before all tests in scope, `afterAll` once after all.

**6. Why prefer `beforeEach` to `beforeAll`?**
`beforeAll` shares state across tests, which creates order dependence and flakiness. `beforeEach` keeps each test independent and can use per-test fixtures like `page`.

**7. Can `beforeAll` use the `page` fixture?**
No. `beforeAll` runs once per worker, and `page` is a per-test fixture. Use `beforeEach`, or create your own page from `browser`.

**8. What does `test.step` give you?**
Named, grouped steps in the report and trace, so a failure shows which step failed.

**9. Explain `skip`, `fixme`, `fail`, `slow` and `only`.**
`skip` doesn't run it. `fixme` doesn't run it because of a known bug. `fail` expects it to fail and flags it if it starts passing. `slow` triples the timeout. `only` runs just that test.

**10. How do you run only smoke tests?**
Tag them (such as `@smoke`) and run `npx playwright test --grep @smoke`.

**11. What is serial mode and when would you use it?**
`test.describe.configure({ mode: 'serial' })` runs tests in order and skips the rest after a failure. Use it only for a truly dependent chain, and prefer independent tests.

**12. Why must tests be independent?**
So they can run in any order and in parallel, and a failure in one doesn't cascade. It's the basis of fast, reliable suites.

**13. What does `fullyParallel: true` require of your tests?**
That they don't share or depend on state, because tests in the same file may run at the same time.

**14. What is Arrange, Act, Assert?**
A test structure: set up the starting state, perform the action under test, then verify the outcome.

**15. Why are fixtures often better than hooks?**
They're reusable across files, can be typed, only run when requested, and handle setup and cleanup together. Stage 3 builds custom ones.

## Lesson 2.7 — Practice

1. Take two tests that both start with `await page.goto('/shop')` and move the `goto` into a `beforeEach`.
2. Write a `describe` block named "Login" with two tests and a `beforeEach` that opens `/login`.
3. Add `test.step` blocks named "Open cart" and "Check totals" to a test.
4. Tag a test as `@smoke`. Write the command to run only smoke tests, and the command to run everything except `@slow`.
5. Explain why `test.only` left in a commit is dangerous, and which config setting guards against it.
6. A teammate's tests create a user in test 1 and edit it in test 2, with serial mode. What would you suggest and why?
7. Explain what `{ page, request }` means in a test's parameter, in terms of destructuring and fixtures.

**Suggested answers**

1.
```typescript
test.beforeEach(async ({ page }) => {
  await page.goto('/shop');
});
```
2.
```typescript
test.describe('Login', () => {
  test.beforeEach(async ({ page }) => { await page.goto('/login'); });
  test('shows the form', async ({ page }) => { /* ... */ });
  test('rejects a wrong password', async ({ page }) => { /* ... */ });
});
```
3.
```typescript
await test.step('Open cart', async () => { /* ... */ });
await test.step('Check totals', async () => { /* ... */ });
```
4. `test('login works @smoke', ...)`, then `npx playwright test --grep @smoke` and `npx playwright test --grep-invert @slow`.
5. It makes the run execute only that test and skip the rest, so CI would be green without running the suite. `forbidOnly: !!process.env.CI` fails the run when `.only` exists.
6. Make each test create its own data (through an API call or a fixture), so they're independent and can run in parallel. Serial chains are slow, fragile and skip everything after the first failure.
7. The test function receives one object. `{ page, request }` destructures it to take the `page` and `request` properties. Those are built-in fixtures: Playwright sets them up for this test, and cleans them up afterwards.

---

# Appendix A — CI/CD: running Playwright from Jenkins (with Squash) and GitHub Actions

> **Caveat on Squash:** the Playwright, Jenkins and GitHub Actions parts below are standard. The Squash integration details (field names, how results come back) differ between Squash TM versions and plugins (the classic automation server integration vs Squash Orchestrator). Confirm the exact setup with your Squash administrator.

## A.1 Make the tests selectable and reportable

Whatever the CI tool, you need two things in the Playwright project.

**1. Tags and scripts** so a pipeline can pick a subset (`package.json`):

```json
"scripts": {
  "test": "playwright test",
  "test:smoke": "playwright test --grep @smoke",
  "test:regression": "playwright test --grep @regression"
}
```

```typescript
test('shows the heading', { tag: '@smoke' }, async ({ page }) => { ... });
```

**2. A machine-readable report** next to the human one, in `playwright.config.ts`:

```typescript
reporter: [
  ['html', { open: 'never' }],
  ['list'],
  ['junit', { outputFile: 'results/junit.xml' }],
],
```

`CI=true` (set automatically by GitHub Actions, and set by us in Jenkins) makes your config use 2 retries, 2 workers and `forbidOnly`.

## A.2 Jenkins with Squash

### The idea

Squash TM is the **test management** tool, where test cases, campaigns and results live. Jenkins is the **execution server**. Squash doesn't run Playwright itself. It asks Jenkins to run the automated tests, then reads the results back.

```text
Squash TM (test cases + campaigns)
   |  "run these automated tests"
   v
Jenkins job (fetches the repo, runs Playwright)
   |  results (JUnit XML / HTML report)
   v
Squash TM (shows pass/fail per test case)
```

### What has to be set up

1. **In the Playwright repo:** tests selectable by tag or title (`--grep`), and a JUnit report (A.1).
2. **A parameterized Jenkins job** that accepts what Squash sends (a test list, tag or name).
3. **In Squash TM (admin side):**
   - Register Jenkins as an **automation server** (Administration, Servers): Jenkins URL plus credentials or an API token.
   - In the project, link the automation server and the Jenkins job.
   - On each **test case**, mark it as automated and give it the **automated test reference**, a technical name that tells Jenkins how to find the test (commonly the file path plus the test title; your team defines the format).
   - Put the test cases into a **campaign** (iteration or test suite). Running the campaign sends the automated ones to Jenkins.

### A Jenkinsfile that supports "one test", "a suite" or "all tests"

```groovy
pipeline {
  agent any

  parameters {
    string(name: 'TEST_PATTERN', defaultValue: '', description: 'Test title or tag (empty = all)')
    choice(name: 'SUITE', choices: ['all', 'smoke', 'regression'], description: 'Suite to run')
  }

  environment {
    CI = 'true'
  }

  stages {
    stage('Checkout') {
      steps {
        // Option A: job uses "Pipeline script from SCM"
        checkout scm

        // Option B: pasted script, name the repo yourself
        // git branch: 'main', url: 'https://github.com/your-org/your-repo.git', credentialsId: 'git-creds'
      }
    }

    stage('Install') {
      steps {
        sh 'npm ci'
        sh 'npx playwright install --with-deps'
      }
    }

    stage('Test') {
      steps {
        script {
          def cmd = 'npx playwright test'
          if (params.TEST_PATTERN?.trim()) {
            cmd += " --grep \"${params.TEST_PATTERN}\""
          } else if (params.SUITE != 'all') {
            cmd += " --grep @${params.SUITE}"
          }
          sh cmd
        }
      }
    }
  }

  post {
    always {
      junit 'results/junit.xml'
      archiveArtifacts artifacts: 'playwright-report/**, test-results/**', allowEmptyArchive: true
    }
  }
}
```

| Squash action | Jenkins gets | Command run |
|---|---|---|
| Run **one test case** | `TEST_PATTERN = "shows the heading"` | `npx playwright test --grep "shows the heading"` |
| Run a **suite** | `SUITE = smoke` | `npx playwright test --grep @smoke` |
| Run **everything** | nothing | `npx playwright test` |

### Fetching the code (checkout)

| Job type | Does Jenkins fetch the code? |
|---|---|
| **Pipeline script from SCM** (Jenkins reads the `Jenkinsfile` from your Git repo) | **Yes, automatically.** A declarative pipeline does an implicit `checkout scm`. |
| **Pipeline script pasted into the job UI**, or a **Freestyle job** | **No.** Add a checkout or Git step yourself (as in the `Checkout` stage above). |

Notes:
- "Fetch" and "checkout" both mean pulling the repo's files onto the Jenkins machine.
- `credentialsId` refers to credentials stored in Jenkins (Manage Jenkins, Credentials), so passwords never appear in the file.
- Jenkins needs **Node.js** on the agent (the NodeJS plugin, or a Docker agent). `sh` assumes Linux; on a Windows agent use `bat`.
- `npx playwright install --with-deps` installs browsers and system libraries. Alternatively, use the official Playwright Docker image as the agent.
- Archiving the report and traces lets you debug failures from the build page.

## A.3 GitHub Actions: smoke on pull request, full suite on push

**Goal:** on a **pull request**, run **smoke** tests (fast feedback). On a **push to `main`**, run the **full** suite.

File: `.github/workflows/playwright.yml`

```yaml
name: Playwright tests

on:
  pull_request:
    branches: [main]
  push:
    branches: [main]
  workflow_dispatch:          # lets you run it manually from the Actions tab

jobs:
  smoke:
    name: Smoke (pull request)
    if: github.event_name == 'pull_request'
    runs-on: ubuntu-latest
    timeout-minutes: 15
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 22
          cache: npm
      - run: npm ci
      - run: npx playwright install --with-deps chromium
      - run: npm run test:smoke
      - uses: actions/upload-artifact@v4
        if: ${{ !cancelled() }}
        with:
          name: playwright-report-smoke
          path: playwright-report/
          retention-days: 14

  full:
    name: Full suite (push to main)
    if: github.event_name == 'push'
    runs-on: ubuntu-latest
    timeout-minutes: 45
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 22
          cache: npm
      - run: npm ci
      - run: npx playwright install --with-deps
      - run: npm test
      - uses: actions/upload-artifact@v4
        if: ${{ !cancelled() }}
        with:
          name: playwright-report-full
          path: playwright-report/
          retention-days: 14
```

| Piece | Meaning |
|---|---|
| `on: pull_request / push` | What triggers the workflow |
| `if: github.event_name == ...` | Run a job only for one trigger, so PRs get smoke and pushes get the full suite |
| `runs-on: ubuntu-latest` | The machine to run on |
| `actions/checkout` | Fetches your code (the same as Jenkins' `checkout scm`) |
| `actions/setup-node` with `cache: npm` | Installs Node and caches dependencies for speed |
| `npm ci` | Clean, exact install from `package-lock.json` (Stage 0) |
| `npx playwright install --with-deps` | Downloads browsers and system libraries |
| `upload-artifact` with `!cancelled()` | Uploads the HTML report even if tests failed |
| `CI` variable | GitHub Actions sets `CI=true` automatically, so your config uses 2 retries, 2 workers and `forbidOnly` |

**Making smoke a required check:** in the GitHub repo, go to Settings, Branches, add a protection rule for `main`, and require the **Smoke** status check to pass before merging. That is how a failing smoke test blocks a bad PR.

**Optional upgrades (interview talking points):**
- **Sharding** splits tests across machines: `npx playwright test --shard=1/4` in a matrix job.
- **Matrix** runs several browsers: `strategy.matrix.project: [chromium, firefox, webkit]` with `--project=${{ matrix.project }}`.
- **Nightly schedule:** `on: schedule: - cron: '0 2 * * *'` for the full regression.
- **Secrets:** store credentials in repo **Secrets** and pass them with `env: PASSWORD: ${{ secrets.PASSWORD }}`, never in code.
- **Merging reports** from shards with Playwright's blob reporter.

## A.4 Jenkins + Squash vs GitHub Actions

| | Jenkins + Squash | GitHub Actions |
|---|---|---|
| Triggered by | Squash campaign, schedule, or manual | PR, push, schedule, manual |
| Selecting tests | Job parameters, then `--grep` | Separate jobs or scripts per event, `--grep` |
| Results | JUnit XML, read by Jenkins and Squash | Artifacts, status checks on the PR |
| Config location | Jenkins UI, `Jenkinsfile` and Squash admin | A YAML file in the repo |

**What to say in an interview:**

> "I make tests selectable with tags and `--grep`, emit a JUnit report, and use `CI=true` so the config switches to retries and limited workers. In GitHub Actions I trigger smoke on pull requests and the full suite on pushes to main, and upload the HTML report as an artifact. In Jenkins I use a parameterized pipeline that Squash can call, passing the test pattern or suite."

## Appendix A — Q&A with answers

**1. How would you run only one test case from Jenkins?**
Make the job parameterized with a test pattern, and run `npx playwright test --grep "<title>"`. Squash passes the automated test reference as that parameter.

**2. Does Squash execute the Playwright tests?**
No. Squash TM manages test cases and campaigns, asks the execution server (Jenkins) to run the automated tests, and reads the results back.

**3. Does Jenkins fetch the code on its own?**
With "Pipeline script from SCM", yes: the pipeline does an implicit checkout. With a pasted script or a Freestyle job, you must add a checkout or Git step.

**4. How would you run smoke tests on a pull request and everything on a push to main in GitHub Actions?**
Use `on: pull_request` and `on: push`, with two jobs gated by `if: github.event_name == ...`. The PR job runs `npm run test:smoke` and the push job runs `npm test`.

**5. How do you stop a PR merging if smoke tests fail?**
Make the Smoke job a required status check in the branch protection rule for `main`.

**6. Why does `CI=true` matter?**
Your config reads `process.env.CI` to turn on retries, limit workers and enable `forbidOnly`.

**7. Why upload the report as an artifact with `!cancelled()`?**
So the HTML report and traces are available even when tests failed, which is when you need them.

**8. How would you speed up a large suite in CI?**
Shard across machines (`--shard=1/4`), run browsers in a matrix, cache dependencies, and run only smoke on PRs.

---

# Appendix B — The JUnit report format

**JUnit** is two things:

| | Meaning |
|---|---|
| **JUnit (the framework)** | A Java library for writing tests. Playwright doesn't use it. |
| **JUnit XML (the report format)** | A simple XML layout that describes test results. It became a **de facto standard** that tools across all languages understand. |

Playwright has nothing to do with Java here. Its `junit` reporter just **writes a results file in that XML layout**:

```xml
<testsuites>
  <testsuite name="home.spec.ts" tests="2" failures="0">
    <testcase name="shows the heading" time="1.2"/>
    <testcase name="can open the shop" time="0.9"/>
  </testsuite>
</testsuites>
```

**Why use it?** The tools around your tests already know how to read it:
- **Jenkins:** the `junit` step reads the file and shows pass/fail counts, trends and failed test names on the build page.
- **Squash TM, Azure DevOps, GitLab, TeamCity** and others import it to update results.
- Pytest, Cypress, Jest and many other frameworks also write it, so one format works across a company.

| Playwright reporter | Output | Good for |
|---|---|---|
| `html` | A browsable report | Humans debugging |
| `junit` | XML | CI tools, Jenkins and Squash |
| `json` | JSON | Custom tooling |
| `github` | GitHub annotations | GitHub Actions |

Typical CI config uses both: `html` for people and `junit` for tools.

**Q: Why does a TypeScript project use a "JUnit" reporter?**
Because "JUnit XML" is the common result format CI tools read, not a Java dependency. Playwright just writes that file layout.

---

# Appendix C — Selenium vs Playwright (preview)

**Yes, we are covering this.** The full lesson, with interview-style answers, is planned for Stage 5, once you've seen the whole of Playwright. Here is a first-look table so the terms are familiar.

| Area | Selenium | Playwright |
|---|---|---|
| Browser control | Through a separate driver (ChromeDriver, GeckoDriver) using the WebDriver protocol | Directly to the browser, with its own browser builds |
| Waiting | Implicit, explicit and fluent waits you write yourself | **Auto-waiting** built into every action, plus retrying assertions |
| Element handles | `WebElement` references that can go stale | Lazy **locators** re-evaluated on each use |
| Test runner | None built in (use TestNG, JUnit, pytest...) | Built in (`@playwright/test`): parallelism, retries, fixtures, reporters |
| Isolation | New browser or manual cleanup | A new **BrowserContext** per test: fast and isolated |
| Debugging | Logs and screenshots, third-party tools | Trace Viewer, UI mode, codegen, inspector |
| Network | Limited | Built-in interception, mocking, waiting for responses |
| Languages | Java, Python, C#, JavaScript, Ruby and more | TypeScript, JavaScript, Python, Java, .NET |
| Browsers | Many, including older ones and real devices (via grids) | Chromium, Firefox, WebKit (and Chrome or Edge channels) |
| Mobile | Appium for native apps | Emulation only; no native app testing |
| Ecosystem and maturity | Very large, long history, huge existing suites | Newer, growing fast |

The full lesson in Stage 5 will also cover when you would still choose Selenium, how to migrate, and the classic interview questions.

---

# Stage 2 Part 4 — Mixed review (interview style)

**1. A test needs to check that a banner disappears after saving. Which assertion?**
`await expect(banner).toBeHidden()` (or `toHaveCount(0)` if it must be removed), because web-first assertions retry.

**2. Why shouldn't tests share state through `beforeAll`?**
It creates order dependence and breaks parallel runs, which is a classic source of flakiness.

**3. What does `{ page, request }` give a test?**
Two built-in fixtures, created fresh for that test and cleaned up afterwards.

**4. How would you run smoke tests on every pull request?**
Tag them `@smoke`, add an npm script, and trigger it on `pull_request` in GitHub Actions (or via a Jenkins parameter).

**5. A pipeline shows green but a feature is broken. How could the tests have passed?**
Missing assertions, a missing `await` on an assertion, a `test.only` hiding other tests, or checks that don't verify outcomes.

**6. Why add a JUnit reporter if you already have the HTML report?**
The HTML report is for people. CI tools and test management systems read the JUnit XML.

---

# Glossary

| Word | Meaning |
|------|---------|
| **Arrange, Act, Assert** | Set up, perform the action, verify the result |
| **Artifact** | A file a CI run saves (such as the HTML report) |
| **Assertion / matcher** | A check / the specific check method such as `toBeVisible()` |
| **Campaign (Squash)** | A group of test cases executed together |
| **Fixture** | Something set up for a test, handed in, and cleaned up afterwards |
| **Hook** | Code that runs before or after tests (`beforeEach` and so on) |
| **JUnit XML** | A standard XML layout for test results, read by many CI tools |
| **Jenkinsfile** | A file that defines a Jenkins pipeline as code |
| **Pipeline** | An automated sequence of CI steps |
| **Smoke test** | A small, fast set of critical checks |
| **Regression suite** | The full set of tests that guard existing behaviour |
| **Shard** | One slice of the test suite run on a separate machine |
| **Soft assertion** | An assertion that records a failure but doesn't stop the test |
| **Tag** | A label in a test title or option used to select tests |
| **Web-first assertion** | An `expect(locator)` assertion that retries until it passes or times out |
| **Workflow (GitHub Actions)** | A YAML file defining automated jobs on events |

---

# Pending work

**TypeScript lessons (after Stage 2):** 1.9 Promises and `async`/`await`; 1.10 Modules; 1.11 Classes; 1.12 `extends`, `super`, `abstract`, `implements`; 1.13 Generics; 1.14 `interface` vs `type` and utility types; 1.15 Data (JSON, `process.env`, string and array methods); 1.16 `tsconfig` and linting.

**Stage 2 remaining:** 2.8 Frames, tabs, dialogs, uploads and downloads; 2.9 Network (waiting and mocking); 2.10 Debugging (UI mode, trace viewer, codegen, reports).

**Later stages:** Stage 3 (project structure, POM, custom fixtures, data), Stage 4 (Playwright MCP), Stage 5 (interview gap closure: strategy, CI/CD in depth, flaky tests, API testing, Selenium vs Playwright, behavioural, mock interviews).

---

*End of Stage 2, Part 4. Next: Lesson 2.8 — Frames, tabs, dialogs, uploads and downloads.*
