# Stage 2, Part 3 — Playwright from Zero: Auto-Waiting, `await` and Timeouts

**Audience:** Someone who knows nothing about Playwright. TypeScript Lessons 1.1 to 1.8 are assumed. **TypeScript Lessons 1.9 to 1.16 are still pending**, including the full lesson on Promises and `async`/`await`. This document explains `await` as far as Playwright tests need, with plenty of examples, and Lesson 1.9 will go deeper.

| Lesson | Topic |
|--------|-------|
| 2.5 | Auto-waiting, actionability, `await`, what "done" means, missing `await`, Selenium wait types, timeouts |

This part also contains the clarifications from our discussion: *`await` vs auto-waiting*, *what "click completed" means*, and *what happens without `await`*.

---

# Lesson 2.5 — Auto-waiting, `await` and timeouts

This lesson explains why Playwright tests are far less flaky than older tools, and it answers one of the most common interview questions: *"How does Playwright handle waiting?"*

## 2.5.1 The problem: web pages are not instant

A test runs in microseconds. A web page doesn't. After you click "Add to cart":

- The browser sends a request, which takes some time.
- The server replies, which takes unpredictable time.
- JavaScript updates the page, which takes more time.
- An animation might slide a panel in.

If the test tries to click or check something **before** the page is ready, it fails even though the app is fine. The test is faster than the page. That is the root cause of most **flaky tests**.

```text
Test:  click Add -> read cart count -> ...
Page:  click Add ......... (request) ......... cart count updated
                  ^ test reads here: still the old value -> fails
```

## 2.5.2 Two separate problems, two separate solutions

This is the single most important idea in the lesson.

| Problem | Question | Solution |
|---|---|---|
| **A. Order of your commands** | "Should my test pause until this command finishes before running the next line?" | **`await`** |
| **B. Readiness of the target** | "Is the element I'm about to act on ready?" | **Auto-waiting** |

They are **different mechanisms**, they live in different places, and neither replaces the other.

| | What it is | Who does it |
|---|---|---|
| **`await`** | A JavaScript keyword: "pause my test code until this Promise finishes" | JavaScript |
| **Auto-waiting** | Playwright's internal loop that retries until the element is ready, then acts | Playwright |

## 2.5.3 A human example: a Google search

You open Google, type "shoes" and press Enter. Then you wait for the results to load, look for the first result and click it. You never think about waiting: your eyes do it for you. A test script is a fast robot. It does the next step the instant it finishes the last one, unless told otherwise.

### Problem A: `await` (order of commands)

```typescript
page.goto('https://google.com');                 // no await
page.getByRole('combobox').fill('shoes');
```

Without `await`, the robot says: "I started opening Google. Next command!" It doesn't wait for the page to open, and tries to type into a blank page.

```text
Time ->  0 ms         1 ms              800 ms
Robot:   goto starts  fill tries (!)    ...
Browser: loading..................       page ready
                      ^ page not ready, fails
```

With `await`:

```typescript
await page.goto('https://google.com');           // robot waits until the page has loaded
await page.getByRole('combobox').fill('shoes');
```

```text
Time ->  0 ms         800 ms             801 ms
Robot:   goto starts  (waiting)......... goto done -> fill starts
Browser: loading..................       page ready
```

**`await` means: "Don't start my next line until this command has finished."** It is about the **order of your commands**.

### Problem B: auto-waiting (readiness of the target)

Now suppose the search page has loaded, and you write:

```typescript
await page.getByRole('combobox').fill('shoes');
await page.keyboard.press('Enter');
await page.getByRole('link', { name: 'Shoes - Online shop' }).click();
```

After pressing Enter, Google takes time to fetch results. When the robot reaches the third line, the link **doesn't exist yet**. The `await` on `press('Enter')` finished, because Enter was pressed. `await` can't help here: that command did its job. Now `click()` starts and the link isn't on the page.

An older tool would fail at once with "element not found". Playwright's `click()` works like a patient person:

```text
click() starts, looking for the link:
   0 ms   not found yet... waiting
 100 ms   not found yet... waiting
 300 ms   not found yet... waiting
 650 ms   found! But it's still fading in (not stable)... waiting
 750 ms   found, visible, stable, enabled, not covered -> CLICK
```

Playwright keeps checking, up to 15 seconds in your config (`actionTimeout`). If the link shows up at 750 ms, it clicks at 750 ms. If it never shows up, the test fails at 15 s with an explanation.

**Auto-waiting means: "Before I do this action, I'll wait until the element is actually ready."** It is about **whether the target is ready**.

### Both together in one line

```typescript
await page.getByRole('link', { name: 'Shoes - Online shop' }).click();
```

| Piece | Job |
|---|---|
| `page.getByRole(...)` | Describes which element (no waiting, no `await`) |
| `.click()` | **Auto-waits** inside for the element to be ready, then clicks |
| `await` | Makes your test not move to the next line until `click()` has finished |

```text
await starts watching the click() command
   |
   |-- click() begins
   |      |-- auto-wait: link not there... not there... found... stable...
   |      |-- clicks
   |-- click() finished
   |
await done -> next line runs
```

**`await` sits outside, watching the whole command. Auto-waiting sits inside the command, waiting for the element.**

### The waiter analogy

You tell a waiter: "Bring me the menu, then take my order."

- **`await`** = the waiter finishes bringing the menu *before* starting to take your order. (Order of tasks.)
- **Auto-waiting** = when taking your order, the waiter checks you're ready to speak and not still reading. (Readiness of the thing being acted on.)

## 2.5.4 What actually happens inside a call: the real order

```typescript
await page.getByRole('button').click();
```

1. `click()` is **called**, and it **immediately returns a Promise** (a "pending" one).
2. In the background, Playwright does the work: **auto-wait** until the button is ready, then **perform the click**.
3. When that work finishes, the Promise **resolves** (success) or **rejects** (failure, such as a timeout).
4. `await` is what makes *your test code* stay paused from step 1 until step 3.

```text
Your code:   call click() ──> [paused by await ................] ──> next line
Playwright:                    auto-wait ... click performed ... Promise resolves
```

`await` is not a step that comes *after* auto-waiting. It is your code *watching* the whole call from the outside.

## 2.5.5 What "done" means for each action

`await` knows nothing about browsers. It only waits for a **Promise** to settle. Playwright decides when that happens.

```text
You:        await page.goto('/shop')
Playwright: sends "navigate" to the browser, watches the browser's events,
            and when the 'load' event fires, it resolves the Promise.
await:      sees the Promise resolved -> runs the next line.
```

The order is: the browser reports, Playwright decides "done", the Promise resolves, `await` continues.

| Action | Counts as done when |
|---|---|
| `goto` | The page's `load` event has fired (by default) |
| `click` | The click was delivered to the page (not "everything it triggered finished") |
| `fill` | The value has been set and the input events fired |
| `textContent` | The text has been read |
| `expect(...).toBeVisible()` | The assertion passed (or timed out and failed) |

### The Promise does not return `true`

A resolved Promise gives back a **value**, and the value depends on the method:

| Call | Resolves with |
|---|---|
| `await page.goto('/shop')` | A `Response` object (or `null`) |
| `await locator.click()` | Nothing (`void`) |
| `await locator.textContent()` | `string \| null` |
| `await locator.count()` | A `number` |
| `await locator.isVisible()` | `true` or `false` |

For `click()`, "done" simply means the Promise resolved without an error. If the action fails or times out, the Promise is **rejected** and `await` throws an error, which fails the test.

```typescript
const response = await page.goto('/shop');
console.log(response?.status());     // 200
```

## 2.5.6 "Click completed" does not mean "the page finished reacting"

`click()` is done when Playwright has:
1. Passed the actionability checks (visible, stable, enabled, not covered).
2. Scrolled the element into view.
3. Sent the real mouse events (move, down, up) to the browser at the element's position.
4. Got confirmation back from the browser that those events were dispatched.

**That is all.** It does **not** mean "everything the click triggered has finished".

```text
click() timeline

  auto-wait for button ready ........ (retrying)
  send mouse down/up ................
  browser confirms: click delivered   <- click() is DONE here, await finishes
  ------------------------------------------------------------
  After this, the app does its own work (not tracked by click):
     save request to server ......... 400 ms
     server responds
     page navigates / grid re-renders  700 ms
```

So when `await ...click()` returns, the page may still be saving, with the next screen not shown yet.

### The example: "Save" goes back to the main grid

You bridge the gap with the **next step's auto-waiting**:

```typescript
await page.getByRole('button', { name: 'Save' }).click();    // click delivered

// Now wait for the RESULT of the save:
await expect(page.getByRole('grid')).toBeVisible();           // retries until grid appears
await expect(page.getByText('Saved successfully')).toBeVisible();
```

```text
click() delivered ........ await done, next line starts
expect(grid).toBeVisible():  grid not there... not there... (retrying, up to 5 s)
                             ...grid appears at 700 ms -> passes
```

**Case 1: the click triggers a page navigation.** The next assertion works on the new page, because locators are re-evaluated on each retry:

```typescript
await page.getByRole('button', { name: 'Save' }).click();
await expect(page).toHaveURL(/grid/);
await expect(page.getByRole('grid')).toBeVisible();
```

**Case 2: a single-page app updates in place.** There is no page load at all. JavaScript sends a request and redraws. Nothing in `click()` could know when that finishes, so wait for a visible result:

```typescript
await page.getByRole('button', { name: 'Save' }).click();
await expect(page.getByTestId('spinner')).toBeHidden();
await expect(page.getByRole('row')).toHaveCount(10);
```

**To wait for the server response itself**, start waiting *before* the click so you can't miss it:

```typescript
const responsePromise = page.waitForResponse(
  (r) => r.url().includes('/api/save') && r.status() === 200
);
await page.getByRole('button', { name: 'Save' }).click();
await responsePromise;
await expect(page.getByRole('grid')).toBeVisible();
```

(This stores a Promise in a variable, which Lesson 1.9 explains fully. Lesson 2.9 covers network waiting.)

### Why it is designed this way

If `click()` waited for "everything the click causes", it couldn't know what to wait for. A save might trigger a page load, a spinner, a toast, three API calls, or nothing visible. Only **you** know what "done" means for your test. So the rule is:

> **An action finishes when the action itself is delivered. You tell the test what result to wait for, by asserting on it.**

**The practical rule: after any action that changes the page, add an assertion for the expected result.** It both verifies the behaviour and holds the test until the page is ready.

## 2.5.7 What happens without `await`

```typescript
page.getByRole('button').click();        // no await
page.getByLabel('Email').fill('a@b.com');
```

Is it parallel? Not true parallel, because JavaScript runs on one thread, but the effect is similar:

1. `click()` is called. It starts its work in the background and returns a pending Promise.
2. Without `await`, your code **doesn't pause** and moves to the next line.
3. `fill()` is called and also starts in the background.
4. Both are now **in progress at the same time**, each with its **own** auto-wait.

```text
click():  auto-wait for button ......... [click happens]
fill():   auto-wait for email field ..... [fill happens]
          both started at the same moment, each finishes when its own element is ready
```

### Auto-waiting is per element, not per step

Auto-waiting only answers: *"is **my** element ready?"* It does **not** answer: *"has the previous step finished?"*

So `fill()` doesn't wait for `click()` to complete. It only waits for the Email field.

- If the field is **already on the page**, `fill` runs right away, **possibly before the click**.
- If the field only appears **after** the click, `fill` waits for it by luck, and it works by accident. That's why such tests pass sometimes and fail on a slow day.

### A case where it clearly breaks

```typescript
page.getByLabel('Email').fill('a@b.com');                       // no await
page.getByRole('button', { name: 'Submit' }).click();           // no await
```

Both elements are already on the page, so both are ready at once. Both actions start immediately, and the order the browser receives them isn't under your control:

```text
Possible result:  click Submit -> fill Email     (form submitted EMPTY)
```

With `await`, the order is guaranteed: fill completes, then click.

### What goes wrong without `await`

| Problem | Example |
|---|---|
| **Wrong order** | `fill` may happen before the click that was supposed to open the form |
| **Test ends too early** | The test function returns while actions are still in flight, so the test may pass without checking anything, or Playwright closes the page mid-action |
| **Errors are lost** | If `click()` fails later, the Promise rejects with nobody watching: an "unhandled rejection", reported confusingly, on another line or in another test |
| **Assertions run early** | `expect(...)` may run before the page has changed |
| **Flakiness** | Passes on a fast machine, fails on a slow one |

A typical symptom is a test that passes in `--headed` mode (slower) and fails headless.

### The most dangerous case: a missing `await` on an assertion

```typescript
expect(page.getByText('Saved')).toBeVisible();   // no await
```

The assertion is **started but never watched**. The test moves on and may finish and report **PASS** even though the text never appeared. The test looks green but verifies nothing.

### When running without `await` is intentional

You can start several things together deliberately with `Promise.all`:

```typescript
await Promise.all([
  page.waitForResponse('**/api/save'),
  page.getByRole('button', { name: 'Save' }).click(),
]);
```

This starts both and waits for **both** to finish. It still uses `await`. Lesson 1.9 covers it.

### Split of responsibilities

| Tool | Guarantees |
|---|---|
| **Auto-waiting** | *This* action waits for *its own* element to be ready |
| **`await`** | *This* action finishes before the *next* action starts |

Auto-waiting protects each step individually. `await` keeps the steps in sequence. Drop `await`, and auto-waiting can't give the sequence back.

Linting help: the ESLint rule `@typescript-eslint/no-floating-promises` flags any Promise you forgot to `await` (Lesson 1.16).

## 2.5.8 The old solutions, and why they fail

**1. Fixed sleeps:**
```typescript
await page.waitForTimeout(5000);   // wait 5 seconds, always
```
- Too long when the page is fast: slow test suite.
- Too short when the page is slow: still flaky.
- It's guessing.

**2. Manual waits you must write before every step** (Selenium style). Forget one and you have a flaky test, and the code fills with boilerplate.

## 2.5.9 Selenium's wait types and the Playwright equivalents

A favourite interview comparison.

### Implicit wait
A **global setting**: "when you try to find an element, keep trying for up to N seconds."
- Applies to every element lookup.
- It only covers **finding** the element, not whether it's clickable, visible or enabled.
- Mixing it with explicit waits causes unpredictable timing.

```java
driver.manage().timeouts().implicitlyWait(Duration.ofSeconds(10));
```

### Explicit wait
A wait you write for **one specific condition**, with a timeout.

```java
new WebDriverWait(driver, Duration.ofSeconds(10))
    .until(ExpectedConditions.elementToBeClickable(By.id("save")));
```
- Flexible, but you must remember it before **every** risky step.

### Fluent wait
An explicit wait that you **configure in more detail**: the maximum timeout, the **polling interval** (how often to re-check), and which exceptions to **ignore** while waiting.

```java
new FluentWait<>(driver)
    .withTimeout(Duration.ofSeconds(30))
    .pollingEvery(Duration.ofMillis(200))
    .ignoring(NoSuchElementException.class)
    .until(d -> d.findElement(By.id("save")));
```

| | Scope | Condition | Customisable |
|---|---|---|---|
| Implicit | Global, element lookup only | Element exists | Only the timeout |
| Explicit | One call | Any expected condition | Timeout |
| Fluent | One call | Any condition | Timeout, polling, ignored exceptions |

### Playwright equivalents

| Selenium wait | Playwright equivalent |
|---|---|
| Implicit wait | **Not needed.** Auto-waiting is built into every locator action, and checks much more than "does it exist". |
| Explicit wait | `locator.waitFor({ state })`, `page.waitForURL(...)`, `page.waitForResponse(...)`, and **web-first assertions** like `expect(locator).toBeVisible()` |
| Fluent wait | `expect.poll(...)` and `expect(...).toPass({ intervals, timeout })`, where you set the polling interval and timeout |

```typescript
// Fluent-style: custom polling for a condition
await expect.poll(async () => {
  const response = await page.request.get('/api/status');
  return response.status();
}, { intervals: [500, 1000, 2000], timeout: 20_000 }).toBe(200);
```

## 2.5.10 Part 1 of auto-waiting: actionability checks

Before an action, Playwright checks conditions depending on the action:

| Check | Meaning | Why it matters |
|---|---|---|
| **Attached** | The element exists in the page's DOM | It may still be rendering |
| **Visible** | It has size and isn't `visibility: hidden` | Users can't click what they can't see |
| **Stable** | Its position isn't changing (two frames in a row) | Avoids clicking mid-animation, where the button moves away |
| **Receives events** | Nothing covers it at the click point | Overlays, loaders and modals can block clicks |
| **Enabled** | Not `disabled` | A disabled button can't be clicked |
| **Editable** | Enabled and not read-only | Needed for `fill` |

| Action | Visible | Stable | Receives events | Enabled | Editable |
|---|---|---|---|---|---|
| `click`, `dblclick`, `check`, `uncheck`, `tap` | Yes | Yes | Yes | Yes | |
| `hover` | Yes | Yes | Yes | | |
| `fill`, `clear` | Yes | | | Yes | Yes |
| `selectOption` | Yes | | | Yes | |
| `press`, `focus`, `textContent` | | | | | |

Actions like `textContent()` only need the element to be **attached**.

If any check fails, Playwright **retries** until all pass or the timeout hits. The element exists but is covered by a spinner? It waits for the spinner to go. The button is disabled until a form is valid? It waits until it's enabled.

A failure message shows the log of these waits:

```text
Error: locator.click: Timeout 15000ms exceeded.
  - waiting for getByRole('button', { name: 'Save' })
  -   locator resolved to <button disabled>Save</button>
  -   element is not enabled - waiting...
```

**Reading these messages is a real skill.** They tell you exactly which condition was never met.

## 2.5.11 Part 2 of auto-waiting: retrying assertions (web-first)

Assertions starting with `expect(locator)` also wait. They keep re-checking until they pass or time out:

```typescript
await expect(page.getByText('Added to cart')).toBeVisible();
await expect(page.getByTestId('cart-count')).toHaveText('1');
await expect(page).toHaveURL(/cart/);
```

If the cart count is `0` for 400 ms and then becomes `1`, the assertion passes as soon as it sees `1`. It fails only if it never becomes `1` within the assertion timeout (default 5 s).

```typescript
// Retries (web-first) - GOOD
await expect(page.getByTestId('cart-count')).toHaveText('1');

// Reads once, no retry - FLAKY
const count = await page.getByTestId('cart-count').textContent();
expect(count).toBe('1');
```

In the second version, `textContent()` reads the value *right now*. If the page hasn't updated, you read `'0'`, the check fails and nothing retries. Lesson 2.6 covers all assertions.

## 2.5.12 What auto-waiting does NOT do

1. **Wait for things you don't touch.** It waits for an element *you act on or assert on*. `page.url()` or `locator.count()` don't wait.
2. **Wait for the application's data to be "right".** If the cart shows `0` and you expect `1`, it waits for `1` only if you use a web-first assertion.
3. **Wait for background processes** like an API call whose result you care about, unless you wait for it explicitly (`waitForResponse`, Lesson 2.9).
4. **Fix bad locators.** A wrong locator just waits until timeout and fails.
5. **Replace understanding the app.** For a table that loads rows in stages, `toHaveCount(5)` waits for 5, but `count()` doesn't.
6. **Keep your commands in order.** That is `await`'s job.

## 2.5.13 Explicit waits you still sometimes need

| Need | Tool |
|---|---|
| Wait for a URL change | `await page.waitForURL('**/cart')` (or `expect(page).toHaveURL`) |
| Wait for an element state | `await locator.waitFor({ state: 'visible' })` (`'attached'`, `'hidden'`, `'detached'`) |
| Wait for a network response | `await page.waitForResponse(...)` (Lesson 2.9) |
| Wait for a custom condition | `await expect.poll(() => ...)` or `expect(...).toPass()` |
| Wait for a load state | `await page.waitForLoadState('domcontentloaded')` |

**Discouraged:**
- `waitForTimeout(n)`: fixed sleep. Use only for debugging, never to "fix" a test.
- `waitForLoadState('networkidle')`: waits until there's no network activity for 500 ms. Unreliable on modern pages with polling, analytics and websockets. Wait for a specific element instead.

```typescript
await page.getByRole('button', { name: 'Search' }).click();

// Wait for the results spinner to disappear before reading the results
await page.getByTestId('spinner').waitFor({ state: 'hidden' });
await expect(page.getByTestId('result-row')).toHaveCount(10);
```

## 2.5.14 The timeouts, layer by layer

```text
Test timeout (30 s default)  <- the whole test
  ├── Action timeout (actionTimeout)         <- one click/fill (yours: 15 s)
  ├── Navigation timeout (navigationTimeout) <- goto/reload (yours: 30 s)
  └── Expect timeout (expect.timeout)         <- one assertion (default 5 s)
```

| Timeout | Where set | Default | Applies to |
|---|---|---|---|
| Test | `timeout` in config, or `test.setTimeout()` | 30 s | The whole test, including hooks and fixtures |
| Action | `use.actionTimeout` | 0 (no separate limit) | A single action |
| Navigation | `use.navigationTimeout` | 0 (no separate limit) | `goto`, `reload` etc. |
| Expect | `expect.timeout` in config | 5 s | One web-first assertion |

A `click` can wait up to `actionTimeout`, but if the *test timeout* runs out first, the test fails with the test timeout error. If you set a big `actionTimeout`, make sure the test timeout is large enough.

```typescript
await locator.click({ timeout: 5_000 });                 // this action only
await expect(locator).toBeVisible({ timeout: 10_000 });  // this assertion only
test.setTimeout(60_000);                                  // this test only
test.slow();                                              // triple the test timeout
```

A slow test often signals a problem. Raising a timeout should be a considered decision, not a reflex.

## 2.5.15 Seeing auto-waiting in action

1. Find a page on the playground where content loads after a delay, or a button disabled at first.
2. Write a test that clicks it **without** any wait.
3. Run with `--headed`, or open the **Trace Viewer**. Each action in the trace shows how long it waited and for what.

## 2.5.16 How it connects to flakiness

| Cause | Playwright's solution |
|---|---|
| Element not there yet | Auto-wait for attached and visible |
| Element animating | Auto-wait for stable |
| Spinner or modal covering the button | Auto-wait for receives events |
| Value not updated yet | Web-first (retrying) assertions |
| Missing `await` | Lint rule and careful review (Lesson 1.9) |
| Fixed sleeps | Replace with condition-based waits |
| Shared test data | Isolate data per test (Stage 3) |

Not all flakiness is timing. Shared state, order dependencies, unstable environments and non-deterministic data (dates, random IDs) also cause it. Stage 5 covers flaky tests in depth.

## 2.5.17 Interview answer, in one paragraph

> "Playwright has auto-waiting built in. Before an action like click, it checks that the element is attached, visible, stable, enabled and not covered by another element, retrying until they pass or the action times out. Separately, `await` makes my test code wait for the action's Promise to settle, which keeps the steps in order. Assertions with `expect(locator)` are web-first: they retry until the condition holds or the expect timeout expires. That removes most manual waits. I avoid fixed sleeps and `networkidle`, and use explicit waits like `waitFor`, `waitForURL` or `waitForResponse` only for things I'm not directly acting on."

## Lesson 2.5 — Q&A with answers

**1. What is auto-waiting?**
Playwright automatically waits for an element to be ready before each action, and retries web-first assertions until they pass or time out. You don't write wait code for normal interactions.

**2. What is the difference between `await` and auto-waiting?**
`await` is JavaScript: it pauses your test code until the action's Promise settles, so steps run in order. Auto-waiting is inside Playwright: before acting, it waits for the target element to be ready. `await` is about order; auto-waiting is about readiness.

**3. In `await page.getByRole('button').click()`, which part waits for the button to be clickable, and which part stops the next line running early?**
`click()` (via auto-waiting) waits for the button. `await` stops the next line running early.

**4. What does `click()` count as "done"?**
The click was delivered to the page: actionability checks passed, the mouse events were sent and the browser acknowledged them. It does not mean everything the click triggered has finished.

**5. After clicking Save, how do you know the grid page has loaded?**
Add an assertion for the result, such as `await expect(page.getByRole('grid')).toBeVisible()`. Its retrying (auto-waiting) holds the test until the grid appears.

**6. Does a resolved Promise from `click()` return `true`?**
No. `click()` resolves with nothing (`void`). If it fails, the Promise rejects and `await` throws. Only methods like `isVisible()` return true or false.

**7. What does `goto` count as done?**
By default, when the page's `load` event has fired. It resolves with a `Response` (or `null`).

**8. What happens if you forget `await` before an action?**
The action starts in the background and your code moves on at once. Steps may run in the wrong order, errors can be lost, the test may end early, and the test becomes flaky.

**9. Why doesn't auto-waiting rescue a missing `await`?**
Auto-waiting is per element: it only waits for *that action's own element* to be ready. It doesn't wait for the previous step to finish. If both elements are already present, both actions start immediately in an uncontrolled order.

**10. Why is a missing `await` on `expect(...)` especially dangerous?**
The assertion starts but nobody watches it, so the test can finish and pass without checking anything.

**11. Explain Selenium's implicit, explicit and fluent waits.**
Implicit: a global timeout when finding elements. Explicit: a condition-based wait for one step. Fluent: an explicit wait with a custom polling interval and ignored exceptions.

**12. What are the Playwright equivalents?**
Implicit: unnecessary, because auto-waiting is built in. Explicit: `waitFor`, `waitForURL`, `waitForResponse` and web-first assertions. Fluent: `expect.poll` and `toPass` with custom intervals and timeout.

**13. What does Playwright check before a click?**
That the element is attached, visible, stable, receives events (not covered) and enabled.

**14. What does "stable" mean, and why check it?**
The element's position has stopped changing for two animation frames. It avoids clicking while something is animating, where the click would miss.

**15. Do all actions check the same things?**
No. `click` checks visible, stable, receives events and enabled. `fill` checks visible, enabled and editable. `textContent` only needs the element attached.

**16. What is a web-first assertion?**
An `expect(locator)` assertion that automatically retries until it passes or the assertion timeout is reached.

**17. Why is this flaky, and how do you fix it?**
```typescript
const text = await locator.textContent();
expect(text).toBe('Saved');
```
`textContent()` reads once with no retry. Use `await expect(locator).toHaveText('Saved')`.

**18. Why is `waitForTimeout` discouraged, and why avoid `networkidle`?**
`waitForTimeout` is a fixed sleep: slow if the page is quick, flaky if it's slow. `networkidle` is unreliable on modern pages that keep polling or hold websockets. Wait for a specific element or response instead.

**19. Name the main timeouts and their defaults.**
Test: 30 s. Expect: 5 s. Action and navigation: no separate limit by default (bounded by the test timeout), set to 15 s and 30 s in your config.

**20. When do you still need an explicit wait?**
When waiting for something you're not directly acting on: a URL change, a spinner disappearing, a specific network response, or a custom polling condition.

**21. If auto-waiting exists, why can tests still be flaky?**
Causes outside timing: shared or non-deterministic data, order dependencies, unstable environments, missing `await`, non-retrying checks and bad locators.

## Lesson 2.5 — Practice

1. Describe step by step what happens when you call `await page.getByRole('button', { name: 'Save' }).click()` and the button is disabled for 2 seconds.
2. List five reasons a click might wait before happening.
3. Rewrite as a retrying assertion: read a counter's text with `textContent()` and compare it with `'3'`.
4. Explain why `waitForTimeout(3000)` followed by a click is worse than a plain `click()`.
5. In your own words, explain the difference between `await` and auto-waiting, using the Google search example.
6. Two statements, `page.getByLabel('Email').fill('a@b.com')` and `page.getByRole('button', { name: 'Submit' }).click()`, have no `await`. What can go wrong, and why doesn't auto-waiting prevent it?
7. Read this error and explain what's wrong:
   ```text
   locator.click: Timeout 15000ms exceeded.
     - waiting for getByRole('button', { name: 'Pay' })
     -   locator resolved to <button>Pay</button>
     -   element intercepts pointer events: <div class="overlay">...</div>
   ```
8. After `await page.getByRole('button', { name: 'Save' }).click()`, what do you add so the next step only runs once the grid is back, and why?
9. Map implicit, explicit and fluent waits to Playwright, from memory.

**Suggested answers**

1. Playwright finds the button and sees it's disabled, so it waits and re-checks. After about 2 seconds it becomes enabled, all checks pass and Playwright clicks immediately. `await` holds the test until that finishes. If it stayed disabled past the action timeout, the click would fail with a log saying "element is not enabled".
2. Not attached yet, not visible, still animating, covered by an overlay or spinner, or disabled.
3. `await expect(counter).toHaveText('3');`
4. It always waits 3 seconds even when the page is ready, and may still be too short on a slow day. `click()` already waits only as long as needed.
5. `await` makes the test wait for each command to finish (finish `goto` before typing). Auto-waiting makes each action wait for its target element to be ready (the results link isn't there until Google loads the results).
6. Both elements are already ready, so both actions start at once, in no guaranteed order. The form could be submitted empty. Auto-waiting is per element and can't order the steps. Add `await` to each.
7. The button exists but an overlay is covering it and intercepting clicks. Playwright waited the full time and the overlay never went away. Find out why (a modal or loader not closing), and wait for it to disappear or close it.
8. An assertion on the expected result, such as `await expect(page.getByRole('grid')).toBeVisible()`. `click()` is done when the click is delivered, not when the page has reacted, and the retrying assertion holds the test until the grid appears.
9. Implicit: not needed (auto-waiting). Explicit: `waitFor`, `waitForURL`, `waitForResponse`, web-first assertions. Fluent: `expect.poll` and `toPass`.

---

# Stage 2 Part 3 — Mixed review (interview style)

**1. A test passes with `--headed` but fails headless. What do you suspect first?**
A timing problem: a missing `await`, a non-retrying check, or a race between steps. Headed mode is slower, which hides it.

**2. A click "worked" but the next assertion fails because the page hasn't changed yet. Is `click()` broken?**
No. `click()` is done once the click is delivered. Use a retrying assertion on the expected result.

**3. What is wrong with `expect(locator).toBeVisible();` (no `await`)?**
It's started but never watched, so the test may pass without verifying anything.

**4. Why can `await page.waitForTimeout(2000)` make tests both slow and flaky?**
It waits the full time even when the page is ready, and may be too short when the page is slow.

**5. How would you wait for a save request to finish before checking the screen?**
Start `page.waitForResponse(...)` before the click, click, `await` the response, then assert on the screen.

**6. Explain auto-waiting and `await` to someone who has only used Selenium.**
Selenium needs you to add implicit or explicit waits yourself. Playwright's actions wait for their element to be ready by themselves, and `await` just keeps the commands in order.

---

# Glossary

| Word | Meaning |
|------|---------|
| **Actionability checks** | Conditions Playwright waits for before acting: attached, visible, stable, receiving events, enabled, editable |
| **Auto-waiting** | Playwright retrying until the target is ready, built into actions and web-first assertions |
| **`await`** | Pauses your code until a Promise settles |
| **Explicit wait** | A wait written for one specific condition |
| **Flaky test** | A test that sometimes passes and sometimes fails with no code change |
| **Fluent wait** | An explicit wait with custom polling interval and ignored exceptions |
| **Implicit wait** | A global timeout for finding elements (Selenium) |
| **Polling** | Re-checking a condition at intervals |
| **Promise** | A placeholder for a result that will arrive later; it resolves (success) or rejects (failure) |
| **Race condition** | Outcome depends on which of two things finishes first |
| **Rejected / resolved** | The two outcomes of a Promise: failure and success |
| **Unhandled rejection** | A failed Promise that nothing was watching |
| **Web-first assertion** | An `expect(locator)` assertion that retries until it passes or times out |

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

*End of Stage 2, Part 3. Next: Lesson 2.6 — Assertions.*
