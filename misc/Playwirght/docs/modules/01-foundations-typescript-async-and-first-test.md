# Module 01 — Foundations: The Playwright Stack, TypeScript, Async/Await, and Your First POM Test

**Program:** SDET Playwright training (5-year depth)  
**Practice application:** https://playground.qatools.dev/  
**Repository layout:** Page Object Model with `pages/`, `tests/`, `fixtures/`, `playwright.config.ts`  
**After this module you can:** Explain the full test stack in an interview, write correct `async` test code, run Playwright locally, and read a simple POM + fixture without guessing.

---

## Chapter 1 — Why this module exists

Playwright interviews and on-the-job work assume you understand **three layers at once**:

1. **TypeScript** — the language your tests are written in.  
2. **Asynchronous browser I/O** — the network and rendering never finish “instantly.”  
3. **Playwright Test** — the runner that launches browsers, isolates tests, and reports results.

If you only learn `page.click()` syntax, the first flake or “test passed but didn’t wait” bug will expose a gap. This module builds the mental model **before** we deep-dive locators in Module 02.

**What we built in the repo (you can open these files while reading):**

| File | Purpose |
|------|---------|
| `playwright.config.ts` | Global settings: `baseURL`, timeouts, browser project |
| `fixtures/test-base.ts` | Custom `test` with `homePage` fixture |
| `pages/BasePage.ts` | Shared navigation helper |
| `pages/playground/HomePage.ts` | Locators + actions for the landing page |
| `tests/playground/home.spec.ts` | Two specs: heading visible + navigate to Shop |

**Commands you should run once after reading §8:**

```bash
cd d:\nosave\Playwirght
npm test
```

---

## Chapter 2 — The full stack (JavaScript → TypeScript → Playwright Test → Browser)

### 2.1 What runs when you type `npm test`

On your machine the chain is:

```
Your .spec.ts and page objects (.ts)
        ↓ TypeScript is transpiled on the fly by Playwright
Playwright Test runner
        ↓ launches / connects
Browser (Chromium in our config)
        ↓ speaks
Chrome DevTools Protocol (CDP)
        ↓ automates
DOM + network on playground.qatools.dev
```

**Playwright MCP (Cursor)** is a **parallel lane**: the AI agent uses `@playwright/mcp` to open a browser and return **accessibility snapshots**. That lane is for **exploration and debugging**, not for replacing CI tests. Your **repo tests** are the source of truth.

### 2.2 How this compares to Selenium + Pytest (if that is your background)

| Concept | Selenium + Pytest | Playwright + TypeScript |
|---------|-------------------|-------------------------|
| Language | Python | TypeScript (JavaScript superset) |
| Driver | WebDriver (HTTP to driver exe) | CDP bundled with browser |
| Waiting | Often explicit `WebDriverWait` | Built-in auto-wait on actions/assertions |
| Test runner | Pytest fixtures | Playwright `test` + `test.extend` fixtures |
| Page structure | Page class by convention | Same POM idea; official docs encourage it |

The **POM pattern transfers**. The **syntax and waiting model** do not copy 1:1.

### 2.3 Node.js and npm (why we fixed PATH for MCP)

Playwright Test is distributed as an **npm package** (`@playwright/test`). **Node.js** runs the runner. **npm** / **npx** install packages and CLI tools.

For MCP, Cursor spawns `npx @playwright/mcp@latest`. Without `node` on PATH, MCP never starts. Your portable Node install (v22.x) satisfies the requirement (Playwright MCP asks for Node 20+).

---

## Chapter 3 — JavaScript essentials (TypeScript builds on this)

You do **not** need front-end framework knowledge. You **do** need:

### 3.1 Values and variables

```typescript
const baseUrl = 'https://playground.qatools.dev'; // cannot reassign
let attempts = 0; // can reassign
attempts = 1;
```

Use **`const` by default** in tests unless you reassign.

### 3.2 Functions

```typescript
function add(a: number, b: number): number {
  return a + b;
}

// Arrow function (common in tests):
const double = (n: number): number => n * 2;
```

### 3.3 Objects and destructuring (fixtures use this)

Playwright passes a **fixture object** into your test:

```typescript
test('example', async ({ page, homePage }) => {
  // page and homePage are destructured from the fixture bag
});
```

Understanding **destructuring** prevents confusion when reading `async ({ page }) =>`.

### 3.4 Modules: import / export

```typescript
import { test, expect } from '../../fixtures/test-base';
import { HomePage } from '../pages/playground/HomePage';
export class ShopPage { }
```

Each file is a module. Paths are relative to the file location.

---

## Chapter 4 — TypeScript for SDETs (not application TypeScript)

TypeScript = JavaScript + **optional static types**. Playwright projects usually enable **`strict: true`** in `tsconfig.json`.

### 4.1 Primitive types and annotations

```typescript
let email: string = 'user@example.com';
let timeoutMs: number = 15_000;
let loggedIn: boolean = false;
```

TypeScript catches mistakes **before** run time:

```typescript
loggedIn = 'yes'; // compile error: Type 'string' is not assignable to type 'boolean'
```

### 4.2 Interfaces for test data

```typescript
export interface ShopUser {
  email: string;
  password: string;
}

const demoUser: ShopUser = {
  email: 'demo@qatools.dev',
  password: 'secret', // later: load from env, never commit real secrets
};
```

**Interview point:** Separate **types for data** from **page objects for UI**.

### 4.3 Classes for page objects

```typescript
import { Locator, Page } from '@playwright/test';

export class HomePage {
  readonly mainHeading: Locator;

  constructor(private readonly page: Page) {
    this.mainHeading = page.getByRole('heading', { name: /practise test automation/i });
  }
}
```

- **`readonly`** — locator reference should not change after construction.  
- **`private readonly page`** — shorthand: stores `page` on `this`, only usable inside the class.  
- **`Locator`** — Playwright’s handle for an element query; actions are async.

### 4.4 Union types and literals

```typescript
type BrowserProject = 'chromium' | 'firefox' | 'webkit';
```

Useful when reading `playwright.config.ts` `projects` array.

### 4.5 When to avoid `any`

`any` disables type checking. In frameworks, prefer:

- Proper Playwright types: `Page`, `Locator`, `BrowserContext`  
- `unknown` + validation when parsing JSON from APIs

### 4.6 What you can defer

Generics beyond `Promise<T>`, decorators, advanced conditional types — not required for solid SDET work in the first month.

---

## Chapter 5 — Promises and async/await (the heart of Playwright)

### 5.1 Why asynchrony exists in browser tests

When you “open a page,” the browser must:

1. Resolve DNS and open TCP/TLS  
2. Download HTML, CSS, JS  
3. Execute scripts that may fetch more data  
4. Paint the UI  

None of that completes in zero time. APIs therefore return **Promises**: “I will finish later; here is a handle to that future.”

### 5.2 Promise mental model

A **Promise** is in one of three states:

- **pending** — work in progress  
- **fulfilled** — success, with a value  
- **rejected** — failure, with an error  

```typescript
const p: Promise<void> = page.goto('https://playground.qatools.dev/');
```

`page.goto` does **not** return `void` immediately; it returns `Promise<void>`.

### 5.3 `async` and `await`

```typescript
async function openHome(page: Page): Promise<void> {
  await page.goto('/');
  await page.getByRole('heading').waitFor({ state: 'visible' });
}
```

Rules:

1. **`await` is only legal inside `async` functions** (including test callbacks).  
2. **`await` suspends only that async function**, not the whole Node process.  
3. **Forgotten `await`** is the #1 bug: the test continues before the action finishes → flake or false pass.

**Broken example:**

```typescript
test('broken', async ({ page }) => {
  page.goto('/'); // missing await — race condition
  await expect(page.getByRole('heading')).toBeVisible();
});
```

**Fixed:**

```typescript
test('fixed', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('heading')).toBeVisible();
});
```

### 5.4 Playwright auto-waiting

When you write:

```typescript
await page.getByRole('button', { name: 'Sign in' }).click();
```

Playwright **retries** until:

- Element is attached, visible, stable, receives events, enabled  
- Or **action timeout** (15s in our config)  

You rarely need `Thread.sleep` style pauses.

**Assertions** (`expect(locator).toBeVisible()`) also poll until **expect timeout** (default 5s unless configured).

### 5.5 Parallel async work (when you need it)

```typescript
await Promise.all([
  page.waitForURL(/shop/),
  homePage.goToShop(),
]);
```

Use when two conditions must align (navigation + click). Overuse is rare in UI tests.

### 5.6 `test` hooks are async too

```typescript
test.beforeEach(async ({ homePage }) => {
  await homePage.open();
});
```

---

## Chapter 6 — Playwright Test runner concepts

### 6.1 Test file anatomy

```typescript
import { test, expect } from '../../fixtures/test-base';

test.describe('Playground — Home', () => {
  test('displays the main heading on the landing page', async ({ homePage }) => {
    await homePage.open();
    await expect(homePage.mainHeading).toBeVisible();
  });
});
```

- **`test.describe`** — groups tests for reporting.  
- **`test('title', async ({ fixtures }) => { ... })`** — one scenario; title should read like behaviour.  
- **`expect`** — web-first assertions from `@playwright/test`.

### 6.2 `playwright.config.ts` (our project)

Key fields:

| Field | Our value | Meaning |
|-------|-----------|---------|
| `testDir` | `./tests` | Where specs live |
| `baseURL` | `https://playground.qatools.dev` | `goto('/')` resolves here |
| `fullyParallel` | `true` | Tests in a file can run on different workers |
| `retries` | 2 in CI, 0 locally | Re-run failed tests in CI |
| `trace` | `on-first-retry` | Debug artefact when flaky |
| `projects` | `chromium` | Browser matrix (start with one) |

### 6.3 Fixtures and `test.extend`

Default built-in fixtures include `page`, `context`, `browser`. We **extend**:

```typescript
export const test = base.extend<PlaygroundFixtures>({
  homePage: async ({ page }, use) => {
    await use(new HomePage(page));
  },
});
```

**Lifecycle:**

1. Playwright creates `page`  
2. Your fixture runs: `new HomePage(page)`  
3. **`await use(homePage)`** — control passes to the test  
4. After the test, teardown runs (if you add cleanup after `use`)

**Why extend instead of `new HomePage(page)` in every test?**

- Consistent construction  
- One place to add login / routing later  
- Matches “framework” expectations at senior SDET level

### 6.4 Workers and isolation

Each test gets a **fresh browser context** by default (similar to incognito). No cookies leaked between tests unless you opt into shared state (`storageState` — Module 03).

---

## Chapter 7 — Page Object Model (POM) in this repo

### 7.1 Principles

| Layer | Responsibility |
|-------|------------------|
| **Page object** | Locators + user actions (`open`, `goToShop`) |
| **Test** | Assert expected outcomes |
| **Fixture** | Wire pages and auth |
| **Config** | URLs, timeouts, browsers |

Some teams allow **assertions in page objects** (“verification methods”). We keep assertions in **tests** for clearer failure messages in CI.

### 7.2 `BasePage`

```typescript
export abstract class BasePage {
  constructor(protected readonly page: Page) {}

  protected async goto(path: string): Promise<void> {
    await this.page.goto(path);
  }
}
```

Relative paths respect `baseURL`.

### 7.3 `HomePage` — locators and strict mode lesson

We used:

```typescript
this.mainHeading = page.getByRole('heading', {
  name: /practise test automation/i,
});
```

British spelling **“Practise”** matches the site copy — copy/paste from the app or MCP snapshot, not assumptions.

**Strict mode violation (real failure we hit):**

`getByRole('link', { name: /shop/i })` matched **three** links:

1. Hero CTA `data-testid="cta-shop"`  
2. App card `home-app-shop`  
3. Footer `footer-products`  

Playwright **requires a unique match** for actions like `click()`.

**Fix:** Narrow the locator:

```typescript
this.shopLink = page.getByTestId('cta-shop');
```

`getByTestId` is **fourth** in Playwright’s priority list — acceptable when:

- Product exposes stable `data-testid`  
- Role+name is ambiguous  

**Senior SDET narrative:** Prefer `getByRole` when unique; when marketing repeats labels, use test id or `.filter()` / `nth` with documented reason.

---

## Chapter 8 — Walkthrough: running and debugging

### 8.1 Run all tests

```bash
npm test
```

Expected after fix: **2 passed**.

### 8.2 Headed mode (see the browser)

```bash
npm run test:headed
```

### 8.3 UI Mode (time-travel debug)

```bash
npm run test:ui
```

### 8.4 On failure

- **Screenshot** — `test-results/.../test-failed-1.png`  
- **HTML report** — `npx playwright show-report` or `npm run report`  
- **Trace** (on retry in CI) — `npx playwright show-trace trace.zip`

### 8.5 Playwright MCP workflow (Cursor)

1. Ask agent to `browser_navigate` to playground.  
2. `browser_snapshot` — read roles and names.  
3. Translate to `getByRole` / `getByTestId` in page objects.  
4. **Commit the test** — MCP does not run in your pipeline.

---

## Chapter 9 — Hands-on exercises (with solutions)

### Exercise 1 — Spot the missing await

```typescript
test('ex1', async ({ page }) => {
  page.goto('/');
  const heading = page.getByRole('heading', { level: 1 });
  await expect(heading).toBeVisible();
});
```

**Fix:** `await page.goto('/');`

### Exercise 2 — Type the fixture

Add to `PlaygroundFixtures`:

```typescript
type PlaygroundFixtures = {
  homePage: HomePage;
  playgroundTitle: string;
};
```

Implement fixture `playgroundTitle` returning `'Test Automation Playground'`. Use it in an assertion.

**Solution sketch:**

```typescript
playgroundTitle: async ({}, use) => {
  await use('Test Automation Playground');
},
```

### Exercise 3 — Strict mode

Why is `getByRole('link', { name: /shop/i })` risky on the home page?

**Answer:** Multiple links match; Playwright throws strict mode violation on `click()`.

### Exercise 4 — Interview flash card

**Q:** What is the difference between `actionTimeout` and expect timeout?

**A:** `actionTimeout` (e.g. 15s in `use`) caps **click/fill/goto** retries. **Expect** timeout caps how long **assertions** poll (configurable via `expect: { timeout: ... }` in config). Both are separate knobs.

---

## Chapter 10 — Module 01 checklist

Before Module 02 (Locators deep dive), confirm:

- [ ] You can draw the stack from `.spec.ts` to browser CDP.  
- [ ] You can explain Promise / async / await without notes.  
- [ ] You know why missing `await` causes flakes.  
- [ ] You can describe fixture extension and POM folder roles.  
- [ ] `npm test` passes 2/2 in your clone.  
- [ ] You can explain strict mode and how we fixed Shop navigation.

---

## Chapter 11 — Preview of Module 02

Next module: **Locator strategy in depth** — `getByRole` options, chaining, iframes intro, `filter`, text vs regex, codegen vs hand-written, mapping MCP snapshots to locators, and widget pages on the playground.

---

*End of Module 01 — Foundations*