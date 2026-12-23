# Stage 2, Part 6 — Playwright from Zero: Debugging, Logging, Reporting and Stage 2 Revision

**Audience:** Someone who knows nothing about Playwright. TypeScript Lessons 1.1 to 1.8 are assumed. **TypeScript Lessons 1.9 to 1.16 are still pending.**

| Section | Topic |
|---------|-------|
| Lesson 2.10 | Debugging: reading failures, UI Mode, Trace Viewer, Inspector, codegen, artifacts, flaky tests, CLI options |
| Lesson 2.10b | Logging and reporting: `test.step`, assertion messages, `testInfo`, loggers, reporters, and replacing a Java-style `ReportManager` |
| Stage 2 revision | Cheat sheet and a 30-question mock interview |

---

# Lesson 2.10 — Debugging, tools and reports

Writing tests is half the job. The other half is finding out **why one failed**, quickly. A 5-year SDET is expected to debug confidently, and interviewers often ask "how do you debug a failing test?".

## 2.10.1 A debugging mindset

When a test fails, ask in this order:

1. **Which step failed**, and what was the error message?
2. **What did the page look like** at that moment? (screenshot, trace)
3. **Is it the test, the app or the environment?**
   - Test problem: bad locator, missing `await`, wrong assumption.
   - App problem: a real bug. Report it.
   - Environment problem: slow server, bad data, network.
4. **Does it fail every time or sometimes?** Sometimes means flaky, which points to timing or shared state.
5. **Does it fail locally and on CI, or only on CI?**

## 2.10.2 Reading a failure message

```text
Error: expect(locator).toBeVisible()

Locator: getByRole('heading', { name: 'Welcome' })
Expected: visible
Received: <element(s) not found>
Timeout: 5000ms

Call log:
  - expect.toBeVisible with timeout 5000ms
  - waiting for getByRole('heading', { name: 'Welcome' })

  12 |   await page.goto('/');
> 13 |   await expect(page.getByRole('heading', { name: 'Welcome' })).toBeVisible();
```

| Part | Tells you |
|---|---|
| First line | Which assertion or action failed |
| `Locator` | What it was looking for |
| `Expected` / `Received` | What you wanted and what it found (`not found`, `hidden`, a different text) |
| `Timeout` | How long it kept retrying |
| `Call log` | What Playwright did while waiting: the exact condition it kept seeing |
| Code frame (`>` line) | The line in your test |

The call log is the most valuable part. Examples of what it reveals:

- `locator resolved to 3 elements`: strict mode violation (Lesson 2.3).
- `element is not enabled`: the button was disabled.
- `<div class="overlay"> intercepts pointer events`: something covers the target.
- `element is not stable`: it's animating.
- `waiting for ... element(s) not found`: wrong locator, or it never appeared.

## 2.10.3 The tools

| Tool | Command | Use it for |
|---|---|---|
| **UI Mode** | `npx playwright test --ui` | Daily development and debugging: watch, time travel, rerun |
| **Trace Viewer** | `npx playwright show-trace trace.zip` | Post-mortem of any run, especially CI failures |
| **Inspector / debug mode** | `npx playwright test --debug` | Step through a test line by line |
| **Codegen** | `npx playwright codegen <url>` | Record actions and get locator suggestions |
| **HTML report** | `npx playwright show-report` | Review results, screenshots, traces |
| **VS Code extension** | Run tests, set breakpoints, "pick locator" | Debugging inside the editor |
| **Headed mode** | `--headed` | Watching the browser |
| **`page.pause()`** | Add in code | Stop at a line and open the Inspector |

## 2.10.4 UI Mode

```text
npx playwright test --ui
```

Opens a window with:
- The **list of tests**, with filters and watch mode (reruns on save).
- A **timeline** and the **actions list** for the selected test.
- **Time travel**: hover or click an action to see the page's DOM **before and after** that step.
- Tabs for **Locator pick**, **Call**, **Log**, **Errors**, **Console**, **Network** and **Source**.

It's the best everyday tool, and the one to show in an interview. Your `npm run test:ui` script runs it.

## 2.10.5 The Trace Viewer

A **trace** is a recording of a test run (Lesson 2.2). It contains:

- Every action, with its timing and the log of auto-waiting.
- **DOM snapshots** before, during and after each action. You can inspect them like a live page.
- Screenshots (filmstrip) along the timeline.
- The **Network** tab: every request and response.
- Console messages and errors.
- The source code line for each action.

**Getting a trace**

| How | When |
|---|---|
| `trace: 'on-first-retry'` in config | Your default: recorded when a failing test is retried (on CI) |
| `npx playwright test --trace on` | Force a trace for a local debug run |
| `trace: 'retain-on-failure'` | Record always, keep only failures |
| From the HTML report | Failed tests have a trace link |

**Opening a trace**

```text
npx playwright show-trace test-results/.../trace.zip
```

Or open it from the HTML report. There's also an online viewer at **trace.playwright.dev**: drop the `trace.zip` from a CI run into it, with no local setup.

**Why it matters:** a CI failure you can't reproduce locally is solved by downloading the trace artifact and replaying exactly what the browser saw.

## 2.10.6 Debug mode and the Inspector

```text
npx playwright test home.spec.ts --debug
```

- Runs headed with the **Inspector** window.
- You can **step over** each action, see the highlighted element and edit locators live.
- Great for working out *why a locator doesn't match*.

In code:

```typescript
await page.pause();      // execution stops here and opens the Inspector
```

Remove `page.pause()` before committing.

You can also debug in VS Code: set a breakpoint in the test and use the Playwright extension's "Debug test" option, with **Show browser** ticked.

## 2.10.7 Codegen: generate tests and locators

```text
npx playwright codegen https://playground.qatools.dev
```

- Opens a browser and an Inspector. As you click and type, Playwright **writes the test code**.
- Use the **Pick locator** button to click an element and get the best locator for it.
- Can add assertions (visible, text, value) while recording.
- Options: `--device="iPhone 13"`, `--save-storage=auth.json`, `--target typescript`.

**Treat codegen output as a draft.** It's excellent for learning locator syntax and getting started, but you should clean it up: better names, `describe` structure, Page Objects (Stage 3), and meaningful assertions.

## 2.10.8 Screenshots and videos

Config (`use`):

```typescript
screenshot: 'only-on-failure',     // 'off' | 'on' | 'only-on-failure'
video: 'retain-on-failure',        // 'off' | 'on' | 'retain-on-failure' | 'on-first-retry'
trace: 'on-first-retry',
```

Manual ones:

```typescript
await page.screenshot({ path: 'artifacts/shop.png', fullPage: true });
await page.getByTestId('cart').screenshot({ path: 'artifacts/cart.png' });   // one element
```

| Artifact | Best for |
|---|---|
| Screenshot | A quick look at the failure moment |
| Video | Seeing the whole flow, including intermediate states |
| Trace | Deep inspection (DOM, network, timing). Usually the best of the three |

Videos and traces are heavier, so teams record them only on failure or retry.

## 2.10.9 The HTML report

```text
npx playwright show-report
```

- Lists all tests with status, duration and project.
- Each test shows steps, errors, screenshots, video, trace link and attachments.
- Filter by passed, failed, **flaky** and **skipped**.
- It's a static folder (`playwright-report/`) you can zip, upload as a CI artifact and share.

Other reporters: `list`, `dot`, `line`, `json`, `junit` (CI tools, Part 4 Appendix B), `github`, and third-party ones such as Allure.

## 2.10.10 Debugging common problems

| Symptom | Likely cause | What to do |
|---|---|---|
| "Locator resolved to N elements" | Strict mode violation | Make it specific, scope it, filter |
| "element not found" / timeout | Wrong locator, element in an iframe, or never appeared | Inspect with Pick locator, check iframes and waits |
| "intercepts pointer events" | Overlay, modal or loader on top | Wait for it to go, or close it |
| "element is not enabled" | Button disabled until a condition | Assert and wait for the enabling state |
| Passes headed, fails headless | Timing or window size differences | Check for missing `await`, set viewport |
| Passes locally, fails on CI | Slower machine, data, env variables, parallelism | Download the trace, compare environments |
| Fails only sometimes | Flaky: timing, shared data, order | Use `--repeat-each`, check the trace of a failing run |
| Test passes but the feature is broken | Weak or missing assertions, or a missing `await` | Review assertions |
| Unexpected values | Stale or shared test data | Isolate data per test |

**Finding flaky tests**

```text
npx playwright test home.spec.ts --repeat-each=20
npx playwright test --retries=0 --workers=1       # remove parallelism and retries
```

`--repeat-each=N` runs each test N times to expose flakiness. Running with one worker tells you if parallel interference is the cause.

## 2.10.11 Command-line cheat sheet

| Option | Meaning |
|---|---|
| `--headed` | Show the browser |
| `--ui` | UI Mode |
| `--debug` | Inspector, step through |
| `-g "title"` | Run tests matching a title |
| `--grep @tag`, `--grep-invert @tag` | Select by tag |
| `--project=chromium` | One project |
| `--workers=1` | One worker |
| `--retries=2` | Override retries |
| `--repeat-each=10` | Repeat each test |
| `--trace on` | Force traces |
| `--last-failed` | Rerun only the failures from the last run |
| `--only-changed` | Run only tests related to changed files (git) |
| `--shard=1/4` | Run one quarter of the suite |
| `--list` | List tests without running them |
| `--reporter=list,html` | Choose reporters |
| `--update-snapshots` | Refresh snapshot baselines |
| `--max-failures=5` | Stop after 5 failures |
| `--timeout=60000` | Override the test timeout |
| `--pass-with-no-tests` | Don't fail when nothing matches |

## 2.10.12 A debugging walk-through

**Case:** CI failed with "Timeout waiting for getByRole('button', { name: 'Pay' })".

1. Read the call log: `locator resolved to <button disabled>`. It's disabled.
2. Download the CI artifact, open the **trace**.
3. In the timeline, find the failing action. The DOM snapshot shows the form is **empty**: a previous `fill` didn't run.
4. Look at the actions list: the `fill` has no `await` in the source. It ran concurrently with the click.
5. **Root cause:** a missing `await` (Lesson 2.5), only visible on CI where the machine is slower.
6. Fix: add `await`. Add a lint rule (`no-floating-promises`) to prevent repeats.

This is the kind of story to tell in an interview: how you used the trace and call log to find the root cause, and what you did to stop it happening again.

## Lesson 2.10 — Q&A with answers

**1. What are the first things you look at when a test fails?**
The error message and call log (which condition failed), the failing line, and the screenshot or trace to see the page at that moment.

**2. What does the call log tell you?**
What Playwright did while waiting, and the state it kept seeing: multiple matches, disabled, covered by an overlay, not stable, or not found.

**3. What is the Trace Viewer, and why is it useful on CI?**
It replays a recorded run with DOM snapshots, network, console and timing for each action. You download the trace artifact from CI and see exactly what the browser saw, without reproducing the failure locally.

**4. How do you enable traces, and what is the default in your config?**
`trace` in `use`, or `--trace on` on the command line. Your config uses `'on-first-retry'`, so a trace is recorded when a failing test is retried.

**5. What is UI Mode?**
An interactive runner (`--ui`) with a test list, watch mode, time-travel DOM snapshots, locator picking, network and console tabs.

**6. What does `--debug` or `page.pause()` do?**
Opens the Inspector so you can step through actions and test locators live.

**7. What is codegen, and how should you treat its output?**
A recorder (`codegen <url>`) that writes test code and suggests locators as you click. Treat it as a draft: refactor names, structure and assertions, and move to Page Objects.

**8. Compare screenshots, videos and traces.**
Screenshots show a single moment. Videos show the flow. Traces include DOM snapshots, network, console and action logs, so they're the most useful for diagnosis. Videos and traces are heavier, so keep them on failure or retry.

**9. A test passes headed but fails headless. What do you suspect?**
Timing (a missing `await` or non-retrying check hidden by the slower run) or a different viewport.

**10. A test fails only on CI. How do you investigate?**
Open the trace and report from CI, compare environment (data, variables, resources), reduce parallelism, and check for timing and shared-state issues.

**11. How do you find a flaky test?**
Run it repeatedly with `--repeat-each`, with `--workers=1` and `--retries=0`, and inspect the trace of a failing run. Look for timing, shared data and order dependence.

**12. What does `--last-failed` do?**
Reruns only the tests that failed in the previous run.

**13. How would you share a CI failure with a teammate?**
Send the HTML report or trace artifact. They can open it with `show-report`, `show-trace` or the online trace viewer.

**14. A test passes but the feature is broken. What went wrong with the test?**
Weak or missing assertions, a missing `await` on an assertion, a `test.only` hiding other tests, or checking something other than the real outcome.

## Lesson 2.10 — Practice

1. Run `npx playwright test --ui`. Pick a test, and use the timeline to see the DOM before and after the `goto`.
2. Run a test with `--trace on`, then open the trace with `show-trace` and find the Network tab.
3. Run `npx playwright codegen https://playground.qatools.dev` and record opening the shop. Note the locators it suggests. Which could you improve?
4. Add `await page.pause()` to a test and step through it in the Inspector, then remove it.
5. Run a test 10 times with `--repeat-each=10`. Are all passes?
6. Read this log and say what the problem is:
   ```text
   - waiting for getByRole('button', { name: 'Save' })
   -   locator resolved to <button disabled>Save</button>
   -   element is not enabled - waiting...
   ```
7. In your own words, explain how you'd debug a test that fails only on CI.

**Suggested answers**

1. Selecting an action shows the page snapshot as it was before and after that step.
2. `npx playwright test --trace on`, then `npx playwright show-trace test-results/<folder>/trace.zip`, then the Network tab.
3. Codegen often suggests `getByRole` and `getByText`. Improve by replacing long text matches with regex or test ids, adding assertions, and removing redundant steps.
4. You can step over each action and watch the highlighted element, then delete the `pause()` line.
5. If all 10 pass, it's probably stable. Any failure points to flakiness, so inspect that run's trace.
6. The Save button exists but is disabled, so the test waits until the timeout. Find out why (a required field not filled, a validation failing) and fix the test or report the bug.
7. Download the CI trace and report, read the call log, replay the failing step in the trace, compare data and environment, rerun locally with `--workers=1` and `--repeat-each`, and fix the root cause (often a missing `await`, shared data or timing).

---

# Lesson 2.10b — Logging and reporting (replacing a Java-style `ReportManager`)

In Java frameworks you usually build a `ReportManager` or `logger` yourself, with calls like:

```java
ReportManager.hardAssertTrue(
    definePlanScopePageObject.getDefinePlanScopeTableRow().size() > 0,
    "Define Plan Scope grid should show data rows");
```

Playwright ships most of that, so a lot of the custom layer isn't needed.

## 2.10b.1 Your example, translated

**Direct translation** (same behaviour, a generic assertion with a message):

```typescript
const rowCount = await planScopePage.tableRows.count();
expect(rowCount > 0, 'Define Plan Scope grid should show data rows').toBeTruthy();
```

`expect(value, 'message')` puts your message in the failure output, and `.toBeTruthy()` is the check.

**The better Playwright version** (web-first, retries, and a clearer failure):

```typescript
await expect(
  planScopePage.tableRows,
  'Define Plan Scope grid should show data rows'
).not.toHaveCount(0);
```

Why it's better: the Java style reads `size()` **once**. If the grid is still loading, the check fails or passes by timing (the flakiness from Lesson 2.5). The web-first assertion **retries** until rows appear or the timeout hits, and it reports `Expected: not 0, Received: 0` instead of just "false".

## 2.10b.2 The mapping table

| Java framework idea | Playwright equivalent |
|---|---|
| `hardAssertTrue(cond, msg)` | `expect(cond, msg).toBeTruthy()` or a web-first `await expect(locator, msg).toBe...()` |
| `softAssertTrue(cond, msg)` | `expect.soft(cond, msg).toBeTruthy()` (Lesson 2.6) |
| `logger.info("Clicking Save")` | `await test.step('Click Save', async () => {...})` for structured logs, or `console.log` for temporary notes |
| `ReportManager.pass/fail(...)` | Automatic: every step and assertion result lands in the HTML report |
| Screenshot on failure | `screenshot: 'only-on-failure'` in config (automatic) |
| Attach logs or screenshots to the report | `testInfo.attach(...)` |
| Extent or Allure report | Built-in HTML report, or the Allure or ReportPortal reporters |
| Log4j/SLF4J levels and files | A logger library (pino or winston), or a custom reporter |
| TestNG `Reporter.log` | `console.log`, `test.step`, or `testInfo.annotations` |

## 2.10b.3 Logging options, from simplest to most flexible

**a) `test.step`: the main "log" in Playwright**

```typescript
await test.step('Open Define Plan Scope', async () => {
  await planScopePage.open();
});

await test.step('Verify the grid shows data', async () => {
  await expect(planScopePage.tableRows, 'Grid should show data rows').not.toHaveCount(0);
});
```

Each step appears in the **HTML report and Trace Viewer** with its duration, and a failure points to the failing step. This replaces most `logger.info("...")` lines. Steps can be nested.

**b) `console.log`**

```typescript
console.log('Row count:', rowCount);
```

Appears in the terminal and in the HTML report under the test's "stdout". Good for quick investigation, but noisy at scale.

**c) Assertion messages**

```typescript
await expect(locator, 'Save button should be enabled after filling the form').toBeEnabled();
```

The message appears in the failure, so the report explains the intent.

**d) `testInfo`: attachments and annotations**

`testInfo` is a second parameter available in tests and hooks, giving the test title, status, retry count and output paths.

```typescript
test('example', async ({ page }, testInfo) => {
  testInfo.annotations.push({ type: 'issue', description: 'JIRA-1234' });

  await testInfo.attach('grid-data', {
    body: JSON.stringify(rows, null, 2),
    contentType: 'application/json',
  });

  await testInfo.attach('grid-screenshot', {
    body: await page.screenshot(),
    contentType: 'image/png',
  });
});
```

Attachments show up in the report next to the test. Annotations carry metadata like bug IDs.

**e) A real logger library**

For timestamps, levels (`info`, `warn`, `error`) and file output, use **pino** or **winston**:

```typescript
import pino from 'pino';
export const logger = pino({ level: process.env.LOG_LEVEL ?? 'info' });

logger.info({ rows: rowCount }, 'Grid loaded');
```

Most Playwright suites don't need it, because steps and traces already tell the story.

**f) A custom reporter**

If you need results sent somewhere (a database, Slack, Squash, a dashboard), write a **reporter**. It implements hooks like `onTestEnd` and `onEnd`, and you register it in the config:

```typescript
reporter: [['html'], ['junit', { outputFile: 'results/junit.xml' }], ['./reporters/my-reporter.ts']]
```

**g) Third-party reports**

- **Allure** (`allure-playwright`): rich, popular dashboards with history and categories.
- **ReportPortal**, **Monocart** and others for team-wide reporting.

## 2.10b.4 If you still want a `ReportManager`-style wrapper

Many teams keep a thin wrapper so existing habits carry over, and so every assertion is also logged as a step. It sits on top of Playwright's features, not instead of them:

```typescript
import { expect, test } from '@playwright/test';

export class ReportManager {
  static async hardAssertTrue(condition: boolean, message: string): Promise<void> {
    await test.step(`Assert: ${message}`, async () => {
      expect(condition, message).toBeTruthy();
    });
  }

  static async softAssertTrue(condition: boolean, message: string): Promise<void> {
    await test.step(`Soft assert: ${message}`, async () => {
      expect.soft(condition, message).toBeTruthy();
    });
  }

  static info(message: string): void {
    console.log(`[INFO] ${message}`);
  }
}
```

```typescript
await ReportManager.hardAssertTrue(rowCount > 0, 'Define Plan Scope grid should show data rows');
```

(This uses a class, `static` methods and `Promise<void>`, which are Lessons 1.9 and 1.11. It's here just to show the idea.)

**An important caution:** wrappers like this encourage the **non-retrying** style (`rowCount > 0` computed once), which brings back flakiness. A better wrapper keeps the web-first form:

```typescript
static async expectVisible(locator: Locator, message: string): Promise<void> {
  await test.step(message, async () => {
    await expect(locator, message).toBeVisible();
  });
}
```

Add helper methods for **locator-based** checks, and keep boolean ones only for values that are truly static.

## 2.10b.5 What a good logging approach looks like

| Need | Use |
|---|---|
| Readable test flow in reports | `test.step` |
| Meaningful failure text | Messages on `expect(..., 'message')` |
| Debug a CI failure | Trace, screenshot and video (config), not log files |
| Extra data in the report | `testInfo.attach` |
| Track bugs or links | `testInfo.annotations` |
| Push results elsewhere | Custom reporter, JUnit XML or Allure |
| Quick investigation | Temporary `console.log` |

**Interview answer:**

> "In Playwright, most of what a Java `ReportManager` does is built in. Each `test.step` becomes a named step in the HTML report and trace, assertion messages explain failures, screenshots, video and traces are captured by config, and `testInfo.attach` adds extra evidence. For hard and soft assertions I use `expect` and `expect.soft` with a message, and I prefer web-first assertions on locators so they retry. If a team wants a `ReportManager` wrapper, I'd build it on top of `test.step` and `expect`, and for dashboards I'd use Allure or a custom reporter."

## Lesson 2.10b — Q&A with answers

**1. How do you replace `logger.info` calls in Playwright?**
Wrap actions in `test.step('...')`, so they appear as named steps in the HTML report and trace. Use `console.log` only for temporary notes.

**2. How do you add a message to an assertion, and why?**
`expect(locator, 'message').toBeVisible()`. The message appears in the failure output and explains the intent.

**3. What is `testInfo` for?**
It gives access to the current test's title, status, retry count and output paths, and lets you attach files and add annotations to the report.

**4. Hard vs soft assertions in Playwright?**
Hard: `expect(...)` stops the test at the first failure. Soft: `expect.soft(...)` records the failure and continues, failing the test at the end.

**5. Why is `expect(await locator.count() > 0).toBeTruthy()` weaker than `await expect(locator).not.toHaveCount(0)`?**
The first reads the count once and checks a boolean, so it doesn't retry while the grid loads and gives a vague failure. The second retries until the count is not 0 and reports expected and received values.

**6. When would you write a custom reporter?**
When results must go somewhere custom: a database, a chat channel, a test management tool or a dashboard.

**7. What do Allure and the built-in HTML report offer, and when would you choose each?**
The HTML report is built in and enough for most teams. Allure adds richer dashboards, history and categorisation, which is useful for large teams that need trends and reporting.

## Lesson 2.10b — Practice

1. Rewrite `hardAssertTrue(rows.size() > 0, "Grid should show data")` as a web-first assertion with a message.
2. How would you turn "Clicking Save" log lines into entries visible in the HTML report?
3. How would you attach the grid's row data as a JSON file to the report?
4. Write the soft assertion version of "the title should be 'Shop'".

**Suggested answers**

1. `await expect(rows, 'Grid should show data').not.toHaveCount(0);`
2. Wrap them in `await test.step('Click Save', async () => { ... })`.
3. `await testInfo.attach('rows', { body: JSON.stringify(data), contentType: 'application/json' })`.
4. `await expect.soft(page, 'Title should be Shop').toHaveTitle('Shop');`

---

# Stage 2 revision

## Cheat sheet

**Core model:** Browser contains BrowserContext (isolated, like incognito) contains Page (tab). Each test gets a fresh context and page.

**Test shape**

```typescript
import { test, expect } from '@playwright/test';

test.describe('Feature', () => {
  test.beforeEach(async ({ page }) => { await page.goto('/path'); });

  test('does something @smoke', async ({ page }) => {
    await page.getByRole('button', { name: 'Save' }).click();
    await expect(page.getByText('Saved')).toBeVisible();
  });
});
```

**Locators (priority):** `getByRole`, `getByLabel`, `getByPlaceholder`, `getByText`, `getByAltText`, `getByTitle`, `getByTestId`, then CSS or XPath. Narrow with chaining, `filter({ hasText / has })`, `first()`, `last()`, `nth()`.

**Actions:** `click`, `dblclick`, `fill`, `pressSequentially`, `press`, `check`, `uncheck`, `selectOption`, `hover`, `setInputFiles`, `dragTo`. Reads: `textContent`, `innerText`, `inputValue`, `getAttribute`, `count`.

**Waiting:** auto-waiting (attached, visible, stable, receives events, enabled, editable) for actions. Web-first assertions retry (5 s default). `await` keeps your commands in order. Avoid `waitForTimeout` and `networkidle`.

**Assertions:** web-first on locators and page (`toBeVisible`, `toHaveText`, `toContainText`, `toHaveCount`, `toHaveURL`, `toHaveValue`...); generic on values (`toBe`, `toEqual`...); `.not`; `expect.soft`; `expect.poll`; `toPass`.

**Awkward features:** `frameLocator` for iframes, `waitForEvent('popup' | 'download' | 'filechooser')` before the click, `page.once('dialog', ...)` before the action.

**Network:** `waitForResponse` and `waitForRequest` before the action; `page.route` for `fulfill`, `continue` and `abort`; `request` fixture for API calls.

**Debugging:** read the call log; `--ui`, `--debug`, `--trace on`, `show-trace`, `codegen`, `--repeat-each`, `--last-failed`.

**Config highlights:** `testDir`, `fullyParallel`, `forbidOnly`, `retries`, `workers`, `reporter`, `use` (`baseURL`, `trace`, `screenshot`, `actionTimeout`, `navigationTimeout`), `projects`, `expect.timeout`, `timeout`.

## Mock interview: 30 questions with short answers

**1. What is Playwright, and what makes it different from Selenium?**
A library from Microsoft for controlling Chromium, Firefox and WebKit. It talks to browsers directly, has auto-waiting, a built-in runner, tracing, and isolated contexts.

**2. Explain Browser, BrowserContext and Page.**
Browser: a browser process. Context: an isolated session with its own cookies and storage. Page: a tab in a context.

**3. Why does each test get a new context?**
Isolation and speed: no leaked state, cheap creation, safe parallelism.

**4. What does `async ({ page }) => {}` mean?**
An async arrow function that receives one object. `{ page }` destructures it and takes the `page` fixture.

**5. What is a fixture?**
Something Playwright sets up for a test, passes in and cleans up. Only requested fixtures are created.

**6. What is the locator priority you follow, and why?**
`getByRole` first, then label, placeholder, text, alt, title, test id, and CSS or XPath last. User-facing locators survive UI changes.

**7. What is a strict mode violation?**
A locator matching several elements used for an action. Fix it by being more specific, scoping, filtering or choosing deliberately.

**8. Why is a locator not an element handle?**
It's a recipe re-evaluated on each use, so it never goes stale and it auto-waits.

**9. What is the difference between `await` and auto-waiting?**
`await` keeps commands in order (the code waits for the action's Promise). Auto-waiting makes each action wait for its element to be ready.

**10. What does `click()` consider done?**
That the click was delivered to the page. It doesn't mean the page has finished reacting.

**11. How do you wait for the result of a Save click?**
Assert on the result (`expect(...).toBeVisible()`), or wait for the network response started before the click.

**12. What happens if you forget `await` on an action?**
It runs in the background; steps may be out of order, errors may be lost, and the test becomes flaky.

**13. What is a web-first assertion?**
`expect(locator)` or `expect(page)` assertions that retry until they pass or time out.

**14. Why is `expect(await locator.textContent()).toBe('X')` weak?**
It reads once and doesn't retry. Use `toHaveText`.

**15. `toBe` vs `toEqual`?**
`toBe` checks identity. `toEqual` compares contents deeply.

**16. What does `forbidOnly: !!process.env.CI` do?**
Fails the CI run if a `test.only` is left in, so tests aren't silently skipped.

**17. Why retries on CI but not locally?**
Local failures should show up immediately. CI retries absorb infrastructure noise, and flaky tests are flagged.

**18. What are the main timeouts?**
Test 30 s, expect 5 s, plus optional action and navigation timeouts (15 s and 30 s in your config).

**19. Compare `beforeEach` and `beforeAll`.**
`beforeEach` runs before every test and can use `page`. `beforeAll` runs once per worker, can't use `page`, and risks shared state.

**20. When would you use serial mode?**
Only for a truly dependent chain. Prefer independent tests.

**21. How do you handle an iframe?**
`page.frameLocator(...)`, then chain locators.

**22. How do you handle a new tab?**
Start `waitForEvent('popup')`, click, await it, and use the new `Page` object.

**23. How do you handle a `confirm()` dialog?**
Register `page.once('dialog', d => d.accept())` before the action.

**24. How do you test a file download?**
Start `waitForEvent('download')`, click, await, then check the filename or contents.

**25. How do you mock an API response?**
`page.route(url, route => route.fulfill({...}))`, registered before the navigation.

**26. When do you mock and when do you use the real backend?**
Mock for isolation and rare states. Use real calls for integration and critical journeys.

**27. How do you set up test data quickly?**
Through the `request` fixture (API), not UI clicks.

**28. How do you debug a test that only fails on CI?**
Open the trace and report artifacts, read the call log, compare data and environment, and rerun locally with one worker and repeats.

**29. How do you find flaky tests?**
`--repeat-each`, `--workers=1`, `--retries=0`, and inspect the trace of a failing run.

**30. How do you log and report in Playwright?**
`test.step` for structure, assertion messages, `testInfo.attach`, config-driven traces and screenshots, and JUnit, Allure or a custom reporter for external tools.

---

# Glossary

| Word | Meaning |
|------|---------|
| **Annotation** | Metadata added to a test, such as an issue link |
| **Call log** | The list of what Playwright did while waiting, shown in failures |
| **Codegen** | A recorder that writes test code as you click |
| **Inspector** | A debugging window for stepping through a test |
| **Logger** | A library or helper that writes log messages with levels |
| **Reporter** | Controls how results are output (HTML, JUnit, Allure, custom) |
| **`testInfo`** | An object with details about the running test, used to attach files and annotations |
| **Trace** | A recording of a test run with DOM snapshots, network and logs |
| **Trace Viewer** | The tool that replays a trace |
| **UI Mode** | An interactive runner with time travel and watch mode |

---

# Pending work

**TypeScript lessons (next):** 1.9 Promises and `async`/`await`; 1.10 Modules; 1.11 Classes; 1.12 `extends`, `super`, `abstract`, `implements`; 1.13 Generics; 1.14 `interface` vs `type` and utility types; 1.15 Data (JSON, `process.env`, string and array methods); 1.16 `tsconfig` and linting.

**Later stages:** Stage 3 (project structure, POM, custom fixtures, test data), Stage 4 (Playwright MCP), Stage 5 (interview gap closure: strategy, CI/CD in depth, flaky tests, API testing, Selenium vs Playwright, behavioural, mock interviews).

---

*End of Stage 2. Playwright fundamentals are complete. Next: TypeScript Lesson 1.9 — Promises and `async`/`await`.*
