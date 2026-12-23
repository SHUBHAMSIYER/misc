# Stage 2, Part 1 — Playwright from Zero: What It Is, Your First Test, and the Config File

**Audience:** Someone who knows nothing about Playwright. TypeScript Lessons 1.1 to 1.8 are assumed. **Lessons 1.9 to 1.16 (Promises and `async`/`await`, modules, classes, inheritance, generics, `interface` vs `type` and utility types, data handling, `tsconfig`) are still to be done**, so this document explains `async`, `await` and `import` briefly where needed and points to those lessons.

| Lesson | Topic |
|--------|-------|
| 2.1 | What Playwright is, how it works, your first test, running tests |
| 2.2 | `playwright.config.ts` in detail |

## Stage 2 roadmap

| Lesson | Topic |
|---|---|
| 2.1 | What Playwright is, how it works, your first test, running it |
| 2.2 | `playwright.config.ts` in detail |
| 2.3 | Locators: `getByRole`, `getByText`, `getByTestId` and more |
| 2.4 | Actions: `click`, `fill`, `check`, `selectOption` and more |
| 2.5 | **Auto-waiting, actionability and timeouts** |
| 2.6 | Assertions: web-first `expect`, retrying vs non-retrying |
| 2.7 | Test structure: `describe`, hooks, tags, skip, serial and parallel |
| 2.8 | Frames, tabs, dialogs, uploads and downloads |
| 2.9 | Network: waiting for and mocking requests |
| 2.10 | Debugging: UI mode, trace viewer, codegen, reports |

---

# Lesson 2.1 — What Playwright is and your first test

## 2.1.1 What is Playwright?

**Playwright** is a library for controlling a real web browser from code. It can open a page, click, type, read text and check what's on screen. We use it to write **automated end-to-end (E2E) tests**: tests that behave like a real user going through the application.

Key facts for interviews:

- Made by Microsoft, open source.
- Supports **Chromium** (Chrome and Edge), **Firefox** and **WebKit** (Safari's engine) with one API.
- Supports TypeScript, JavaScript, Python, Java and .NET. We use **TypeScript**.
- Has its own **test runner** (`@playwright/test`), so you don't need Jest or Mocha.
- Has **auto-waiting** built in (Lesson 2.5), the main reason it is less flaky than older tools.

## 2.1.2 Two packages: library vs test runner

| Package | What it is |
|---|---|
| `playwright` | The browser-control library only |
| `@playwright/test` | The library **plus** the test runner (`test`, `expect`, config, reports, parallelism, fixtures) |

Your project uses `@playwright/test`. It's what you install for testing.

## 2.1.3 How Playwright talks to the browser

```text
Your test code (TypeScript, runs in Node.js)
        |
        |  commands over a connection
        v
Browser (Chromium / Firefox / WebKit), controlled directly
        |
        v
The web page
```

- Your test runs in **Node.js**, not inside the browser.
- Playwright sends commands to the browser, such as "click this", and waits for the result.
- Playwright ships its own browser builds, which is why you run `npx playwright install` (Stage 0).
- Because it talks to the browser's internals directly, Playwright knows when the page is ready and can wait automatically.

**Contrast with Selenium:** Selenium goes through a separate driver program (such as ChromeDriver) using the WebDriver protocol. Playwright's approach is faster and gives better waiting, and it has built-in tracing and a test runner. (Stage 5 covers a full comparison.)

## 2.1.4 The Playwright object hierarchy

Four ideas you must be able to explain:

| Object | Meaning | Real-world analogy |
|---|---|---|
| **Browser** | One browser process (e.g. Chromium) | The Chrome application |
| **BrowserContext** | An isolated session inside a browser: its own cookies, storage and login | An incognito window |
| **Page** | One tab within a context | A tab |
| **Locator** | A way to find an element on a page | "That button" |

```text
Browser
  └── BrowserContext (isolated, like incognito)
        ├── Page (tab 1)
        └── Page (tab 2)
```

**Why contexts matter:** each test gets a **fresh context** by default. Tests can't leak cookies or login state into each other, and creating a context is very fast, much faster than launching a new browser. This is why Playwright tests are isolated and can run in parallel.

## 2.1.5 Your first test, line by line

The smallest useful test, in the style of `tests/playground/home.spec.ts`:

```typescript
import { test, expect } from '@playwright/test';

test('shows the heading', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('heading', { name: /practise test automation/i })).toBeVisible();
});
```

**`import { test, expect } from '@playwright/test';`**
You import two things from the package. This is a **named import** (full explanation in Lesson 1.10). `{ test, expect }` is similar in shape to destructuring: take the pieces called `test` and `expect`.

**`test('shows the heading', ... )`**
`test` is a function. You call it with two arguments:
1. A **title**, a string describing the test. It appears in reports.
2. A **function** containing the steps, which Playwright runs for you.

You don't call that function yourself. You hand it to `test`, and Playwright calls it when it runs the tests. (This is the **callback** idea from Lesson 1.3.)

**`async ({ page }) => { ... }`**
- It is an arrow function.
- It takes **one parameter**, which is an object. `{ page }` is destructuring (Lesson 1.6): "pull the `page` property out of that object".
- Playwright creates that object, and its `page` is a **fresh tab in a fresh context**, ready to use.
- `async` marks the function as asynchronous (see 2.1.6).

**`await page.goto('/');`**
Open the URL. `'/'` is relative to `baseURL` from the config, so it becomes `https://playground.qatools.dev/`.

**`await expect(...).toBeVisible();`**
An **assertion**: "this element should be visible". If not, the test fails.

## 2.1.6 What `async` and `await` mean (the short version)

Full coverage is Lesson 1.9. For now you need this much to read test code:

- Browser actions **take time**: loading a page, clicking, waiting for a response. JavaScript can't freeze the program, so these actions don't give a result immediately. They give back a **Promise**: "I'll have a result later".
- **`await`** means "wait here until this finishes, then continue".
- **`await` can only be used inside an `async` function**, which is why the test function says `async`.

```typescript
await page.goto('/');                      // wait for the page to load
await page.getByRole('button').click();    // wait for the click to complete
```

**The rule you must remember:** put `await` in front of Playwright actions and assertions. If you forget it, the next line runs *before* the action finishes, and you get flaky or confusing failures. This is the most common beginner bug, and an interview favourite.

## 2.1.7 Anatomy of a test file

```text
tests/
  playground/
    home.spec.ts       <- a "spec" file: one or more tests
```

- Files ending in `.spec.ts` (or `.test.ts`) are picked up automatically by the runner. The folder comes from `testDir` in `playwright.config.ts` (Lesson 2.2).
- One spec file usually covers one feature or page.
- Each `test(...)` is an independent test with its own browser context.

## 2.1.8 Running tests

From the project root:

| Command | What it does |
|---|---|
| `npx playwright test` | Run all tests, headless (no visible window) |
| `npx playwright test --headed` | Run with a visible browser |
| `npx playwright test home.spec.ts` | Run a single file |
| `npx playwright test -g "heading"` | Run tests whose title contains "heading" |
| `npx playwright test --ui` | Open UI mode, an interactive runner |
| `npx playwright show-report` | Open the last HTML report |

Your project also has `npm` scripts: `npm test`, `npm run test:headed`, `npm run test:ui` and `npm run report`. These are shortcuts for the commands above (from `package.json`, Stage 0).

**Headless vs headed:** headless runs with no window and is faster, so it's the default and used in CI. Headed shows the browser and is useful while writing and debugging.

## 2.1.9 What a test run produces

- The terminal result (`list` reporter) showing passed and failed tests.
- An HTML report in `playwright-report/`.
- On failure, a screenshot and trace, as set in your config (`screenshot: 'only-on-failure'`, `trace: 'on-first-retry'`). They are saved in `test-results/`.

These folders are in `.gitignore` because they're generated output, not source code.

## 2.1.10 How `test` ties to the config

When you run a test, Playwright reads `playwright.config.ts` and:
1. Finds spec files in `testDir`.
2. Applies shared settings from `use` (like `baseURL`, timeouts and trace).
3. Runs each test once per project (your project is `chromium`).
4. Runs tests in parallel across workers.
5. Writes the reports you chose.

## 2.1.11 Common beginner mistakes

| Mistake | What happens | Fix |
|---|---|---|
| Forgetting `await` | Actions race ahead; flaky or odd failures | Always `await` Playwright calls |
| Writing `await` in a non-`async` function | Error | Add `async` to the function |
| Using `page` outside a test | `page` is undefined | Use it only inside the test callback or a fixture |
| Expecting tests to share state | They're isolated by design | Set up what each test needs inside it |
| Hard-coded full URLs everywhere | Painful to change | Use `baseURL` and relative paths |

## Lesson 2.1 — Q&A with answers

**1. What is Playwright, and what is it used for?**
A library, made by Microsoft, for controlling real browsers from code. We use it for automated end-to-end tests that behave like a real user: open pages, click, type and check results.

**2. What browsers does it support?**
Chromium (Chrome and Edge), Firefox and WebKit (Safari's engine), with one API.

**3. What is the difference between `playwright` and `@playwright/test`?**
`playwright` is only the browser-control library. `@playwright/test` includes it plus the test runner: `test`, `expect`, config, parallelism, fixtures and reporting.

**4. How does Playwright talk to the browser?**
Your test runs in Node.js and sends commands directly to the browser, which Playwright launches and controls. There's no separate driver like Selenium's WebDriver. That gives speed and lets Playwright know when the page is ready.

**5. Explain Browser, BrowserContext and Page.**
A Browser is a browser process. A BrowserContext is an isolated session inside it, with its own cookies and storage, like an incognito window. A Page is a single tab in a context.

**6. Why does each test get a new context?**
For isolation: tests can't leak cookies, storage or login state into each other. Contexts are cheap to create, so tests stay fast and can run in parallel.

**7. What does `async ({ page }) => { ... }` mean?**
An asynchronous arrow function that takes one object parameter. `{ page }` pulls the `page` property out of it. Playwright creates that object, and `page` is a fresh tab for this test.

**8. Why do we write `await` before `page.goto('/')`?**
`goto` takes time and returns a Promise. `await` makes the test wait until it finishes before the next line. Without it, later steps would run too early.

**9. Why must the test function be `async`?**
`await` can only be used inside an `async` function.

**10. What is a spec file?**
A test file, normally named `*.spec.ts`, containing one or more `test(...)` blocks. The runner finds them automatically.

**11. What's the difference between headless and headed?**
Headless runs with no visible window, which is faster and used in CI. Headed shows the browser, which is useful for writing and debugging.

**12. How do you run a single test file, or tests matching a name?**
`npx playwright test home.spec.ts`, and `npx playwright test -g "heading"`.

**13. Why does `page.goto('/')` work without a full URL?**
`baseURL` in the config is `https://playground.qatools.dev`, and relative paths are added to it.

**14. Why are `playwright-report/` and `test-results/` in `.gitignore`?**
They're generated output from each run, not source code, and they can be large.

## Lesson 2.1 — Practice

1. Explain in your own words, to someone who has never seen code, what `await page.goto('/')` does.
2. Draw the Browser, BrowserContext and Page hierarchy from memory.
3. Open `tests/playground/home.spec.ts`. Mark: the import, the title, the callback, the `{ page }`, each `await`.
4. In a terminal, run `npm test`, then `npm run test:headed`, then `npm run report`. Note the differences.
5. Run only one test by name with `-g`.
6. Temporarily remove one `await` and run the test. What happens? (Restore it afterwards.)

**Suggested answers**

1. It tells the browser to open the home page, and the test waits until the page has loaded before moving on.
2. `Browser` contains `BrowserContext`s, and each context contains `Page`s.
3. See Section 2.1.5.
4. `test` is headless with terminal output. `test:headed` shows the browser window. `report` opens the HTML report in your browser.
5. `npx playwright test -g "shows the heading"` (use any part of a title).
6. Likely the assertion runs before the page has loaded, so the test may fail or pass flakily. That's why `await` is essential.

---

# Lesson 2.2 — `playwright.config.ts` in detail

This file is the control panel for the whole test run. Here is your file:

```typescript
import { defineConfig, devices } from '@playwright/test';

export default defineConfig({
  testDir: './tests',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  workers: process.env.CI ? 2 : undefined,
  reporter: [['html', { open: 'never' }], ['list']],
  use: {
    baseURL: 'https://playground.qatools.dev',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    actionTimeout: 15_000,
    navigationTimeout: 30_000,
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
});
```

## 2.2.1 The skeleton

**`import { defineConfig, devices } from '@playwright/test';`**
A named import (Lesson 1.10). You take two things from the package:
- `defineConfig`: a helper function.
- `devices`: an object of ready-made device settings (used at the bottom with `...devices['Desktop Chrome']`, the spread from Lesson 1.6).

**`export default defineConfig({ ... });`**
- `defineConfig(...)` takes your settings object and returns it unchanged. Its only job is to give you **autocomplete and type checking** for every option. A typo like `retrys` becomes an error.
- `export default` makes this object the file's main export, so Playwright can load it. (Default exports are explained in Lesson 1.10.)

Everything inside the `{ }` is one object of settings. The names on the left (`testDir`, `retries`, ...) are properties.

## 2.2.2 `testDir: './tests'`

The folder Playwright searches for test files. Any `*.spec.ts` or `*.test.ts` file inside, including subfolders like `tests/playground/`, is run. `./` means "relative to this config file".

**Why it matters:** if you put a spec file outside this folder, it won't run. A common first-day mistake is wondering why a test is "not found".

## 2.2.3 `fullyParallel: true`

Playwright runs **test files** in parallel by default, but tests *inside* one file run one after another. With `fullyParallel: true`, even tests within the same file run in parallel across workers.

- **Benefit:** much faster runs.
- **Requirement:** tests must be **independent**. A test can't depend on another test having run first, or share data that another test changes.

## 2.2.4 `workers: process.env.CI ? 2 : undefined`

A **worker** is a separate process that runs tests. More workers means more parallelism.

Two pieces of syntax, both from earlier lessons:

- `process.env.CI` reads an **environment variable** named `CI`. CI systems like GitHub Actions set `CI=true` automatically. On your own machine it's not set, so it's `undefined` (Lesson 1.7).
- `condition ? a : b` is the **ternary** (Lesson 1.4).

So: on CI use **2 workers**, otherwise `undefined`, which means "let Playwright choose" (by default, about half your CPU cores).

**Why limit workers on CI:** CI machines are often small. Too many parallel browsers cause slowness and timeouts, which look like flaky tests.

## 2.2.5 `retries: process.env.CI ? 2 : 0`

How many times a **failed test is rerun** before being reported as failed.

- Locally: `0`, so failures show up immediately and you fix them.
- On CI: `2`, so a test can run up to 3 times.

A test that fails and then passes on retry is reported as **flaky** (not as passed or failed). Retries are a safety net. They are **not** a fix for flaky tests. A team that depends on retries is hiding problems. (Stage 5 covers flaky tests.)

## 2.2.6 `forbidOnly: !!process.env.CI`

`test.only(...)` runs just one test and skips the rest, handy while debugging. If someone commits it by accident, CI would run only that one test and report green.

`forbidOnly: true` makes the run **fail** if any `test.only` exists.

**What is `!!`?** `!` flips a value to its opposite boolean, and `!!` flips it twice. The result: any value becomes a real `true` or `false`.
- `CI` not set: `undefined` becomes `false`.
- `CI` set to `'true'`: becomes `true`.

So: allowed locally, forbidden on CI.

## 2.2.7 `reporter: [['html', { open: 'never' }], ['list']]`

Reporters control how results are shown. It's an **array** of reporters, each written as `[name, options]`.

| Reporter | What it does |
|---|---|
| `'html'` | Builds a browsable report in `playwright-report/` |
| `'list'` | Prints one line per test in the terminal |
| `'dot'` | One dot per test, compact for CI |
| `'json'`, `'junit'` | Machine-readable output for other tools |
| `'github'` | Annotations in GitHub Actions |

`{ open: 'never' }` stops the HTML report from opening automatically in your browser after a failed run. You open it yourself with `npm run report`. The values `'never'`, `'always'` and `'on-failure'` are a **union of literals** (Lesson 1.5), which is why the editor can autocomplete them.

## 2.2.8 The `use` block

Settings in `use` are **defaults applied to every test**. Tests can override them.

### `baseURL: 'https://playground.qatools.dev'`
The root address. Then `page.goto('/shop')` means `https://playground.qatools.dev/shop`. Changing environments means changing one line, not every test.

### `trace: 'on-first-retry'`
A **trace** is a recording of a test run: every action, a DOM snapshot at each step, network calls, console logs and screenshots. You replay it in the **Trace Viewer**, and it's the best debugging tool Playwright has.

| Value | Meaning |
|---|---|
| `'off'` | Never record |
| `'on'` | Always record (slow, large files) |
| `'on-first-retry'` | Record only when a test is retried after failing |
| `'retain-on-failure'` | Record always, keep only for failures |

`'on-first-retry'` keeps normal runs fast, and only records when something looks wrong. Note: with `retries: 0` locally, no retry happens, so no trace is recorded. Use `--trace on` for a local debug run.

### `screenshot: 'only-on-failure'`
Takes a screenshot when a test fails. Other values: `'off'`, `'on'`.

### `actionTimeout: 15_000` and `navigationTimeout: 30_000`
Time limits, in **milliseconds**. The underscore in `15_000` is just a readability separator, equal to `15000`.
- `actionTimeout`: how long a single action (`click`, `fill`) waits for the element to be ready.
- `navigationTimeout`: how long page loads like `goto` can take.

These tie into auto-waiting, which is Lesson 2.5.

## 2.2.9 `projects`

```typescript
projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
```

A **project** is a named configuration to run the tests against. Typical uses:
- **Browsers:** one project each for Chromium, Firefox and WebKit.
- **Devices:** desktop vs mobile viewport.
- **Environments:** staging vs production.
- **Setup:** a login project that other projects depend on.

Each project has:
- `name`: appears in reports and is used on the command line.
- `use`: settings for this project, merged on top of the top-level `use`.

`{ ...devices['Desktop Chrome'] }`: `devices` is an object from Playwright, with entries named like `'Desktop Chrome'`, `'iPhone 13'`, `'Pixel 7'`. Each entry holds viewport size, user agent, touch support and so on. Spreading it (Lesson 1.6) copies those into `use`.

**Every test runs once per project.** With three browsers, 10 tests become 30 runs.

```typescript
projects: [
  { name: 'chromium', use: { ...devices['Desktop Chrome'] } },
  { name: 'firefox',  use: { ...devices['Desktop Firefox'] } },
  { name: 'mobile',   use: { ...devices['Pixel 7'] } },
],
```

Run one: `npx playwright test --project=firefox`.

## 2.2.10 Settings your file doesn't have (but interviews ask about)

| Setting | Purpose |
|---|---|
| `timeout` | Max time for a whole test (default 30 s) |
| `expect: { timeout }` | Max wait for an assertion to pass (default 5 s) |
| `headless` (in `use`) | Show or hide the browser |
| `viewport` (in `use`) | Window size |
| `video` (in `use`) | Record video: `'off'`, `'on'`, `'retain-on-failure'` |
| `storageState` (in `use`) | Reuse a saved login (cookies and storage) |
| `globalSetup` / `globalTeardown` | Code once before or after all tests |
| `webServer` | Start your app automatically before tests |
| `outputDir` | Where traces, screenshots and videos go |
| `grep` / `grepInvert` | Run or exclude tests by tag or title pattern |
| `dependencies` (in a project) | Run one project before another |

## 2.2.11 The timeouts: how they differ

A classic interview question.

| Timeout | Scope | Default |
|---|---|---|
| `timeout` | The **entire test** | 30 s |
| `expect.timeout` | A single **assertion** | 5 s |
| `actionTimeout` | A single **action** (click, fill) | none (bounded by test timeout) |
| `navigationTimeout` | A single **navigation** | none (bounded by test timeout) |

Your config sets the last two explicitly, so actions fail after 15 s instead of consuming the whole test time.

## 2.2.12 Why the config uses `process.env.CI`

One file, two behaviours:

| | Local | CI |
|---|---|---|
| Retries | 0 | 2 |
| Workers | automatic | 2 |
| `test.only` | allowed | fails the run |

A standard pattern: **fast feedback locally, safety and stability on CI.**

## 2.2.13 Overriding config inside a test file

You don't always edit the config. A spec can change settings for itself:

```typescript
test.use({ viewport: { width: 375, height: 667 } });   // applies to this file or describe block
test.setTimeout(60_000);                                // this test only
```

The most specific setting wins: test, then file, then project, then config top level.

## Lesson 2.2 — Q&A with answers

**1. What does `defineConfig` do?**
It returns your settings object unchanged. Its purpose is to give autocomplete and type checking for config options.

**2. What is `export default` doing in the config?**
It makes the config object the file's main export, so Playwright can find and load it.

**3. What does `testDir` control?**
The folder Playwright searches for spec files. Tests outside it won't run.

**4. What is the difference between parallel by file and `fullyParallel`?**
By default, different files run in parallel but tests within one file run in order. With `fullyParallel: true`, tests in the same file run in parallel too. Tests must then be independent.

**5. What is a worker?**
A separate process that runs tests. More workers means more parallel tests.

**6. Why use `workers: process.env.CI ? 2 : undefined`?**
CI machines are often small, so limiting workers avoids overload and timeout-related flakiness. `undefined` lets Playwright choose locally.

**7. What does `retries` do? Is it a fix for flaky tests?**
It reruns failed tests. A test that fails then passes is reported as flaky. No, it hides the problem rather than fixing it, so root causes still need fixing.

**8. What does `forbidOnly` do, and what is `!!`?**
It fails the run if a `test.only` is present, so a stray `.only` can't silently skip tests on CI. `!!` converts any value to a real boolean.

**9. How is `process.env.CI` set?**
By the CI system, such as GitHub Actions, as an environment variable. It's not set on a developer machine.

**10. What does the `reporter` array mean?**
A list of reporters, each as `[name, options]`. Yours prints a list in the terminal and builds an HTML report that doesn't auto-open.

**11. What is a trace?**
A recording of a test run with actions, DOM snapshots, network, console and screenshots, viewed in the Trace Viewer. It's the main debugging tool.

**12. Why `trace: 'on-first-retry'`?**
It records only when a test is retried after a failure, keeping normal runs fast while giving full detail for failures.

**13. What do `actionTimeout` and `navigationTimeout` mean?**
Maximum time (in milliseconds) a single action, or a page navigation, can take before failing.

**14. What is a project, and how many times does a test run?**
A named configuration (browser, device, environment). Each test runs once per project.

**15. What does `...devices['Desktop Chrome']` do?**
It spreads a ready-made set of Chrome desktop settings (viewport, user agent and more) into the project's `use`.

**16. Explain the difference between `timeout`, `expect.timeout` and `actionTimeout`.**
`timeout` limits the whole test (30 s default). `expect.timeout` limits how long one assertion keeps retrying (5 s default). `actionTimeout` limits one action such as a click.

**17. How do you run only one project?**
`npx playwright test --project=chromium`.

**18. Which wins: config `use` or `test.use` in a file?**
The more specific one: `test.use` in the file overrides the config.

## Lesson 2.2 — Practice

1. In your own words, explain what each line of the config does, without looking at the notes.
2. Write (on paper) a Firefox project.
3. Explain why `retries` is `0` locally and `2` on CI.
4. What would happen if you left `test.only` in a spec and pushed to CI with this config?
5. Which setting would you change to run tests against a staging site?
6. Why can't you see a trace locally when a test fails, and how would you get one?

**Suggested answers**

2. `{ name: 'firefox', use: { ...devices['Desktop Firefox'] } }` added to the `projects` array.
3. Locally you want failures to show immediately so you fix them. On CI, retries absorb occasional infrastructure issues and flag flaky tests.
4. The run fails, because `forbidOnly` is `true` on CI.
5. `baseURL`, ideally read from an environment variable such as `process.env.BASE_URL ?? 'https://playground.qatools.dev'`.
6. `'on-first-retry'` needs a retry, and local `retries` is `0`. Run with `npx playwright test --trace on`.

---

# Stage 2 Part 1 — Mixed review (interview style)

**1. A test passes locally but fails on CI. Which config differences might explain it?**
CI has retries, fewer workers, different environment variables and usually a smaller machine. Check timeouts, parallel interference and environment-specific data.

**2. Why does Playwright give each test its own context?**
Isolation and speed: no shared cookies or state, cheap to create, safe to run in parallel.

**3. What's the first thing you check if an `await` is missing?**
Whether the next line runs before the previous action finishes. That's the cause of many flaky failures.

**4. What does a project give you that a separate config file doesn't?**
One run can cover several browsers, devices or environments with shared settings and a single report.

**5. How do you debug a failure on CI?**
Open the trace and screenshot from the CI artifacts, replay the steps in the Trace Viewer and look at the DOM, network and console at the failing step.

---

# Glossary

| Word | Meaning |
|------|---------|
| **Assertion** | A check that something is true; the test fails if not |
| **`baseURL`** | Root address that relative paths like `'/shop'` are added to |
| **Browser** | A running browser process |
| **BrowserContext** | An isolated session in a browser (cookies, storage), like incognito |
| **CI** | Continuous Integration: a server that runs tests automatically |
| **`defineConfig`** | A helper giving autocomplete and type checks for config |
| **`devices`** | Playwright's built-in device settings |
| **E2E test** | End-to-end test: behaves like a real user through the whole app |
| **Flaky test** | A test that sometimes passes and sometimes fails with no code change |
| **Headless / headed** | Without / with a visible browser window |
| **Locator** | A way to find an element on a page |
| **Page** | One tab in a context |
| **Project** | A named configuration to run tests against (browser, device, environment) |
| **Reporter** | Controls how results are output |
| **Retries** | How many times a failed test is rerun |
| **Spec file** | A test file, usually `*.spec.ts` |
| **Trace** | A recording of a test run, replayed in the Trace Viewer |
| **Worker** | A process that runs tests; more workers means more parallelism |

---

# Pending TypeScript lessons (to be done after Stage 2)

| Lesson | Topic |
|--------|-------|
| 1.9 | Promises, `async`/`await`, missing `await`, `try`/`catch` |
| 1.10 | Modules: `import`/`export`, default vs named |
| 1.11 | Classes: `constructor`, `public`/`private`/`protected`, `readonly` fields |
| 1.12 | `extends`, `super`, `abstract`, `implements` |
| 1.13 | Generics (practical) |
| 1.14 | `interface` vs `type` in depth, utility types |
| 1.15 | Data: JSON, `process.env`, string and array methods |
| 1.16 | `tsconfig.json`, `@types/node`, linting awareness |

---

*End of Stage 2, Part 1. Next: Lesson 2.3 — Locators.*
