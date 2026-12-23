# Stage 2, Part 5 — Playwright from Zero: Frames, Tabs, Dialogs, Files and Network

**Audience:** Someone who knows nothing about Playwright. TypeScript Lessons 1.1 to 1.8 are assumed. **TypeScript Lessons 1.9 to 1.16 are still pending.** Where a Promise is stored in a variable and awaited later (the "listen first, then trigger" pattern), this document explains it as far as needed, and Lesson 1.9 will go deeper.

| Lesson | Topic |
|--------|-------|
| 2.8 | Frames and iframes, tabs and popups, dialogs, file uploads and downloads, other browser features |
| 2.9 | Network: waiting for requests and responses, mocking with `page.route`, the `request` fixture, HAR files |

---

# Lesson 2.8 — Frames, tabs, dialogs, uploads and downloads

These are the "awkward" browser features. Each behaves differently from a plain page, and each causes classic interview questions.

## 2.8.1 Iframes (frames)

An **iframe** is a web page embedded inside another page (a payment form, a video, an ad, an embedded editor). It has its **own document**, separate from the outer page.

**The problem:** a normal locator only searches the **main page**. It can't see inside an iframe.

```typescript
await page.getByLabel('Card number').fill('4242...');   // FAILS: the field is inside an iframe
```

**The fix: `frameLocator`.** First pick the frame, then locate inside it:

```typescript
const frame = page.frameLocator('iframe#payment');
await frame.getByLabel('Card number').fill('4242 4242 4242 4242');
await frame.getByRole('button', { name: 'Pay' }).click();
```

- `page.frameLocator(selector)` finds the iframe element (usually by CSS, such as an id, `name` or `title`).
- Everything chained from it searches **inside** that frame.
- Like all locators it's **lazy and auto-waits**, so you don't need to wait for the frame to load.

Useful variants:

```typescript
page.frameLocator('iframe[title="Payment"]');
page.frameLocator('#outer').frameLocator('#inner');     // nested iframes
page.locator('iframe#payment').contentFrame();           // from a normal locator
page.frames();                                           // list of Frame objects (older style)
```

Checking the content in an assertion works the same way:

```typescript
await expect(frame.getByText('Payment successful')).toBeVisible();
```

**How to tell if something is in an iframe:** in the browser's developer tools, if the element is inside an `<iframe>` in the DOM tree, you need `frameLocator`. A telltale sign: your locator works in the dev tools console but times out in Playwright.

**Shadow DOM is different:** Playwright's locators see through *open* shadow roots automatically, so no special step is needed.

## 2.8.2 Multiple tabs and popups

A click can open a **new tab or window** (a link with `target="_blank"`, or a `window.open()` popup). That new tab is a **new `Page` object**. Your `page` variable still points to the original tab.

### Waiting for the new page

You must start listening for the new page **before** the click that causes it, otherwise you could miss it:

```typescript
const popupPromise = page.waitForEvent('popup');
await page.getByRole('link', { name: 'Open help' }).click();
const popup = await popupPromise;

await popup.waitForLoadState();
await expect(popup).toHaveTitle(/Help/);
await popup.getByRole('button', { name: 'Close' }).click();
```

Step by step:
1. `page.waitForEvent('popup')` **starts waiting** (it returns a Promise, so we store it without `await` yet).
2. The click triggers the new tab.
3. `await popupPromise` waits until the new page has opened, and gives you its `Page`.
4. From now on, use `popup` for that tab and `page` for the original.

### The `Promise.all` form

```typescript
const [popup] = await Promise.all([
  page.waitForEvent('popup'),
  page.getByRole('link', { name: 'Open help' }).click(),
]);
```

It does the same thing in one block: start both, then wait for both. Either style is acceptable.

### Any new page in the context

```typescript
const newPagePromise = context.waitForEvent('page');
await page.getByRole('link', { name: 'Open in new tab' }).click();
const newPage = await newPagePromise;
```

- `page.on('popup')` and `page.waitForEvent('popup')` catch pages **opened by that page**.
- `context.waitForEvent('page')` catches **any** new page in the context.

### Several tabs

```typescript
const pages = context.pages();       // all open tabs
await pages[0].bringToFront();       // switch focus to a tab
```

There's no "switch to window" like Selenium's `switchTo().window()`. You simply **use the Page object you want**. That's one of the nicest differences from Selenium.

## 2.8.3 JavaScript dialogs: alert, confirm, prompt

Browsers have built-in dialog boxes: `alert('Saved!')`, `confirm('Delete?')` and `prompt('Name?')`. They block the page until answered.

**By default, Playwright automatically dismisses (cancels) them.** If your test needs a specific response, register a handler **before** the action that opens the dialog:

```typescript
page.once('dialog', async (dialog) => {
  console.log(dialog.type());        // 'alert', 'confirm', 'prompt' or 'beforeunload'
  console.log(dialog.message());     // the text shown
  await dialog.accept();             // click OK (use dismiss() for Cancel)
});

await page.getByRole('button', { name: 'Delete' }).click();
```

| Method | Meaning |
|---|---|
| `dialog.accept()` | Click OK |
| `dialog.accept('text')` | Type text into a prompt, then OK |
| `dialog.dismiss()` | Click Cancel |
| `dialog.message()` | The message text |
| `dialog.type()` | `alert`, `confirm`, `prompt` or `beforeunload` |

- `page.once('dialog', ...)` handles **the next** dialog. `page.on('dialog', ...)` handles **every** dialog.
- The handler must `accept` or `dismiss`, otherwise the page stays blocked.
- The handler is registered **before** the click, because the dialog appears during the click.

**Custom modals are not dialogs.** A pop-up built with HTML (a `div` with a "Confirm" button) is a normal element. Use locators and click it, no `dialog` event needed. Telling these apart is a favourite interview question: if you can inspect it in the dev tools, it's HTML, not a browser dialog.

## 2.8.4 File uploads

For `<input type="file">`:

```typescript
await page.getByLabel('Upload photo').setInputFiles('data/photo.png');
await page.getByLabel('Upload photo').setInputFiles(['a.png', 'b.png']);     // multiple
await page.getByLabel('Upload photo').setInputFiles([]);                       // clear
```

**Upload without a file input in the DOM:** some sites show a button that opens the OS file chooser. Catch it:

```typescript
const chooserPromise = page.waitForEvent('filechooser');
await page.getByRole('button', { name: 'Choose file' }).click();
const chooser = await chooserPromise;
await chooser.setFiles('data/photo.png');
```

**Upload from memory** (no file on disk):

```typescript
await page.getByLabel('Upload').setInputFiles({
  name: 'note.txt',
  mimeType: 'text/plain',
  buffer: Buffer.from('hello'),
});
```

Paths are relative to where you run the tests (the project root). Keep upload fixtures in a `data/` or `test-data/` folder in the repo.

## 2.8.5 File downloads

A download starts when a click triggers a file save. As with popups, **start waiting before the click**:

```typescript
const downloadPromise = page.waitForEvent('download');
await page.getByRole('button', { name: 'Export CSV' }).click();
const download = await downloadPromise;

console.log(download.suggestedFilename());              // 'report.csv'
await download.saveAs('downloads/report.csv');          // save it somewhere

expect(download.suggestedFilename()).toBe('report.csv');
```

To check the file's contents:

```typescript
import { readFileSync } from 'fs';

const path = await download.path();                     // temporary path of the file
const text = readFileSync(path!, 'utf-8');
expect(text).toContain('Order ID');
```

(`import ... from 'fs'` is a module import, Lesson 1.10. `path!` uses the non-null assertion from 1.6: `path()` can be `null`.)

- Downloaded files are **temporary** and deleted when the context closes, unless you `saveAs`.
- `download.failure()` returns an error text if the download failed.

## 2.8.6 Other browser-level features you may be asked about

| Feature | How |
|---|---|
| **Cookies** | `await context.addCookies([...])`, `await context.cookies()`, `await context.clearCookies()` |
| **Local storage** | `await page.evaluate(() => localStorage.getItem('token'))` |
| **Permissions** (geolocation, notifications) | `use: { permissions: ['geolocation'], geolocation: {...} }` |
| **Viewport and mobile** | `use: { viewport: {...} }` or `devices['Pixel 7']` |
| **Locale, timezone** | `use: { locale: 'de-DE', timezoneId: 'Europe/Berlin' }` |
| **Keyboard and mouse low level** | `page.keyboard`, `page.mouse` |
| **Clipboard** | Grant `clipboard-read` permission, then `page.evaluate` |
| **Run JS in the page** | `await page.evaluate(() => document.title)` |
| **Screenshots and video** | `page.screenshot()`, config `video` |
| **Emulating offline** | `await context.setOffline(true)` |
| **Basic auth** | `use: { httpCredentials: { username, password } }` |

`page.evaluate(fn)` runs a function **inside the browser page** and returns its result. It's the escape hatch for things Playwright has no method for, and a last resort.

## 2.8.7 The common pattern: "listen first, then trigger"

Popups, downloads, file choosers and responses all follow the same rule:

```typescript
const somethingPromise = page.waitForEvent('...');    // 1. start listening
await page.getByRole('button').click();               // 2. trigger the action
const something = await somethingPromise;             // 3. get the result
```

If you click first and then start listening, the event may already have fired and you'd wait until timeout. This is the main reason people see "Timeout exceeded while waiting for event".

## 2.8.8 Common mistakes

| Mistake | Problem | Fix |
|---|---|---|
| Locating inside an iframe with `page.getByRole(...)` | Not found | `page.frameLocator(...)` first |
| Clicking a link that opens a new tab, then using `page` | `page` is still the old tab | Capture the popup and use it |
| Starting `waitForEvent` after the click | Missed the event, times out | Listen first, then click |
| Handling a dialog after the click | The dialog already auto-dismissed | Register the handler before the action |
| Treating an HTML modal as a dialog | Handler never fires | Use normal locators |
| Forgetting `accept` or `dismiss` in a dialog handler | Page stays blocked | Always respond |
| Not waiting for popup page load | Reading too early | `await popup.waitForLoadState()` or use web-first assertions |
| Using `page.evaluate` for things Playwright supports | Harder to read and maintain | Use locators and actions |

## Lesson 2.8 — Q&A with answers

**1. Why can't `page.getByRole(...)` find an element inside an iframe?**
An iframe has its own separate document. Page locators only search the main document, so you must first enter the frame with `page.frameLocator(...)`.

**2. How do you interact with a field inside an iframe?**
`page.frameLocator('iframe#payment').getByLabel('Card number').fill('...')`. Everything chained from `frameLocator` searches inside that frame.

**3. How do you handle a link that opens a new tab?**
Start `page.waitForEvent('popup')` before the click, click, then `await` the promise to get the new `Page`. Use that `Page` object for the new tab.

**4. How do you switch tabs in Playwright?**
There's no switching. You hold a `Page` object for each tab and use the one you want. `bringToFront()` is only for visual focus.

**5. What happens to JavaScript dialogs by default?**
Playwright automatically dismisses them. To respond differently, register `page.once('dialog', ...)` or `page.on('dialog', ...)` before the action that triggers the dialog.

**6. What is the difference between `dialog.accept()` and `dialog.dismiss()`?**
`accept()` clicks OK (with optional text for a prompt). `dismiss()` clicks Cancel.

**7. How do you tell a browser dialog from an HTML modal?**
A browser dialog (`alert`, `confirm`, `prompt`) can't be inspected in the DOM and needs the `dialog` event. An HTML modal is a normal element, handled with locators.

**8. How do you upload a file?**
`await page.getByLabel('Upload').setInputFiles('path/to/file')` for an `<input type="file">`. For a custom button that opens the file chooser, use `waitForEvent('filechooser')` and `chooser.setFiles(...)`.

**9. How do you test a download?**
Start `page.waitForEvent('download')`, click the button, await the download, then check `suggestedFilename()` or read the file via `download.path()`, or save it with `saveAs`.

**10. Why must you start `waitForEvent` before the click?**
The event fires during or right after the click. If you start listening afterwards, you may miss it and the wait times out.

**11. What does `Promise.all` do in the popup example?**
It starts both the wait and the click together and waits for both to complete. It's an alternative to storing the promise in a variable.

**12. What is `page.evaluate` for, and when should you avoid it?**
It runs a function inside the browser page and returns the result, which is useful for things Playwright has no method for. Avoid it when a locator or action can do the job.

**13. How does Playwright handle shadow DOM?**
Role, text and CSS locators automatically pierce open shadow roots, so no special handling is needed.

**14. A locator works in the browser's dev tools console but times out in Playwright. What's the likely cause?**
The element is inside an iframe, so you need `frameLocator`. Other causes: it's in a different tab, or it appears only after an action.

**15. How would you check the contents of a downloaded CSV?**
Get the file path with `download.path()`, read it with Node's `fs`, and use a generic assertion such as `expect(text).toContain('Order ID')`.

## Lesson 2.8 — Practice

1. A payment form is inside `iframe#payment`. Write the lines to fill "Card number" and click "Pay".
2. A "Help" link opens a new tab. Write the code to click it and assert the new tab's title contains "Help".
3. A "Delete" button shows `confirm('Are you sure?')`. Write the code to accept it.
4. Write the code to upload `data/photo.png` through an input labelled "Profile photo".
5. A button "Export CSV" triggers a download. Write code that checks the file name is `report.csv`.
6. Explain why this is wrong, and fix it:
   ```typescript
   await page.getByRole('link', { name: 'Help' }).click();
   const popup = await page.waitForEvent('popup');
   ```
7. A test can find a button in the browser console but Playwright times out. List three things to check.

**Suggested answers**

1.
```typescript
const frame = page.frameLocator('iframe#payment');
await frame.getByLabel('Card number').fill('4242 4242 4242 4242');
await frame.getByRole('button', { name: 'Pay' }).click();
```
2.
```typescript
const popupPromise = page.waitForEvent('popup');
await page.getByRole('link', { name: 'Help' }).click();
const popup = await popupPromise;
await expect(popup).toHaveTitle(/Help/);
```
3.
```typescript
page.once('dialog', (dialog) => dialog.accept());
await page.getByRole('button', { name: 'Delete' }).click();
```
4. `await page.getByLabel('Profile photo').setInputFiles('data/photo.png');`
5.
```typescript
const downloadPromise = page.waitForEvent('download');
await page.getByRole('button', { name: 'Export CSV' }).click();
const download = await downloadPromise;
expect(download.suggestedFilename()).toBe('report.csv');
```
6. The click already happened before the listener started, so the popup event may have fired already and the wait times out. Start `waitForEvent('popup')` first, click, then await it.
7. It's inside an iframe, it's in another tab or page, it only appears after an earlier action (or is hidden or covered), or the locator matches a different element than expected.

---

# Lesson 2.9 — Network, mocking and API calls

So far we've tested what the user sees. But every web page talks to a server in the background. Playwright can watch that traffic, wait for specific responses, **fake** responses, and even call APIs directly.

## 2.9.1 What "network" means in a web app

When you click "Save" or open a page, the browser sends **HTTP requests** and gets **responses**:

```text
Browser ──[ request: POST /api/orders {item: 5} ]──> Server
Browser <──[ response: 201 Created {id: 77} ]────── Server
```

| Term | Meaning |
|---|---|
| **Request** | What the browser sends: URL, **method**, headers, body |
| **Response** | What the server returns: **status code**, headers, body |
| **Method** | `GET` (read), `POST` (create), `PUT`/`PATCH` (update), `DELETE` (remove) |
| **Status code** | `200` OK, `201` created, `204` no content, `400` bad request, `401` unauthenticated, `403` forbidden, `404` not found, `500` server error |
| **JSON** | The usual body format: `{ "id": 77, "name": "Backpack" }` |
| **XHR / fetch** | Browser calls made by JavaScript that fetch data without reloading the page |

## 2.9.2 Why test at the network level?

| Reason | Example |
|---|---|
| **Wait reliably** | Wait for the save request to finish instead of guessing |
| **Verify the real call** | Check the app sent the right data to the server |
| **Make tests fast and stable** | Fake slow or flaky backend responses |
| **Test hard-to-reach states** | Simulate a `500` error, an empty list, a slow server or offline |
| **Set up and clean up data** | Create or delete records through the API, not through slow UI steps |

## 2.9.3 Waiting for a response

From Lesson 2.5: start waiting **before** the action that triggers the request.

```typescript
const responsePromise = page.waitForResponse(
  (response) => response.url().includes('/api/orders') && response.status() === 201
);
await page.getByRole('button', { name: 'Place order' }).click();
const response = await responsePromise;

const body = await response.json();
expect(body.id).toBeDefined();
```

- `page.waitForResponse(predicate)` returns a Promise that resolves when a response matches.
- The **predicate** is a function (a callback, Lesson 1.3) that returns `true` for the response you want.
- `response.url()`, `.status()`, `.json()`, `.text()`, `.headers()` give you the details. `.json()` returns a Promise, so it needs `await`.

Shorter forms:

```typescript
await page.waitForResponse('**/api/orders');            // URL pattern (glob)
await page.waitForResponse(/\/api\/orders$/);           // regex
```

The same idea works for **requests**:

```typescript
const requestPromise = page.waitForRequest('**/api/orders');
await page.getByRole('button', { name: 'Place order' }).click();
const request = await requestPromise;

expect(request.method()).toBe('POST');
expect(request.postDataJSON()).toEqual({ item: 5, quantity: 1 });
```

That's how you verify that the UI sent the correct data.

Using `Promise.all`:

```typescript
const [response] = await Promise.all([
  page.waitForResponse('**/api/orders'),
  page.getByRole('button', { name: 'Place order' }).click(),
]);
```

## 2.9.4 Listening to all traffic

```typescript
page.on('request', (request) => console.log('>>', request.method(), request.url()));
page.on('response', (response) => console.log('<<', response.status(), response.url()));
page.on('requestfailed', (request) => console.log('FAILED', request.url()));
page.on('console', (msg) => console.log('browser console:', msg.text()));
page.on('pageerror', (error) => console.log('page error:', error.message));
```

Useful for debugging and for catching problems like JavaScript errors or failing API calls during a test. Some teams add an automatic check that no `pageerror` happened.

## 2.9.5 Mocking and intercepting: `page.route`

`page.route(urlPattern, handler)` lets you **intercept** matching requests before they reach the server, and decide what to do.

### Fulfil: return a fake response

```typescript
await page.route('**/api/products', async (route) => {
  await route.fulfill({
    status: 200,
    contentType: 'application/json',
    body: JSON.stringify([
      { id: 1, name: 'Test Backpack', price: 10 },
      { id: 2, name: 'Test Shoes', price: 20 },
    ]),
  });
});

await page.goto('/shop');
await expect(page.getByTestId('product-card')).toHaveCount(2);
```

The real server is never called. The page gets your data. This makes tests fast, stable and independent of the backend's data.

### Simulate errors and edge cases

```typescript
await page.route('**/api/products', (route) =>
  route.fulfill({ status: 500, body: 'Server error' })
);
await page.goto('/shop');
await expect(page.getByText('Something went wrong')).toBeVisible();
```

You can test an error banner, an empty state (`[]`), a very long list or a slow response, none of which are easy to produce on a real server.

```typescript
await page.route('**/api/products', (route) => route.abort('failed'));   // network failure
```

### Modify a real response

```typescript
await page.route('**/api/products', async (route) => {
  const response = await route.fetch();           // call the real server
  const json = await response.json();
  json[0].name = 'Changed by test';               // tweak the data
  await route.fulfill({ response, json });        // return the modified response
});
```

### Continue, with changes

```typescript
await page.route('**/*', (route) => {
  if (route.request().resourceType() === 'image') return route.abort();   // block images
  return route.continue();                                                  // let the rest through
});
```

Blocking images, fonts and analytics can speed up tests and remove noise.

| `route` method | Meaning |
|---|---|
| `route.fulfill(...)` | Reply with a fake response |
| `route.continue(...)` | Let the request go to the server (optionally modified) |
| `route.abort(...)` | Fail the request |
| `route.fetch()` | Make the real request yourself, to tweak the response |

**Order matters:** register `page.route(...)` **before** the action or navigation that triggers the request. Routes registered later won't catch earlier requests.

**Scope:** `page.route` applies to one page. `context.route` applies to all pages in the context. A route can be removed with `page.unroute(...)`.

### When to mock, when not to

| Mock when | Use the real backend when |
|---|---|
| Testing UI behaviour in isolation | Checking true end-to-end integration |
| Backend is slow, flaky or unavailable | You need to verify the backend actually works |
| You need rare states (errors, empty, huge data) | Validating real data and contracts |
| Third-party services (payments, maps) | Smoke tests of critical journeys |

A good suite uses both: mostly real E2E for key flows, and mocked tests for edge cases.

## 2.9.6 Calling APIs directly: the `request` fixture

Playwright can make HTTP calls **without a browser page**. The built-in `request` fixture (Lesson 2.7) is an API client:

```typescript
import { test, expect } from '@playwright/test';

test('creates an order through the API', async ({ request }) => {
  const response = await request.post('/api/orders', {
    data: { item: 5, quantity: 1 },
  });

  expect(response.ok()).toBeTruthy();           // status 200-299
  expect(response.status()).toBe(201);

  const body = await response.json();
  expect(body).toMatchObject({ item: 5 });
});
```

| Call | Meaning |
|---|---|
| `request.get(url, { params })` | GET with query parameters |
| `request.post(url, { data })` | POST a JSON body |
| `request.put(...)`, `.patch(...)`, `.delete(...)` | The other methods |
| `response.ok()` | `true` for 200 to 299 |
| `response.status()` | The status code |
| `response.json()` | Parse the body (needs `await`) |

Relative URLs use the config's `baseURL`. Add headers (such as an auth token) in `use.extraHTTPHeaders` in the config or per call:

```typescript
await request.get('/api/me', { headers: { Authorization: `Bearer ${token}` } });
```

### Why API calls inside UI tests are valuable

| Use | Benefit |
|---|---|
| **Arrange data** (create a user or order through the API) | Seconds faster than clicking through the UI |
| **Clean up** after the test | Keeps the environment tidy |
| **Log in** through the API, then reuse the session | Skips repeated UI logins (Stage 3, `storageState`) |
| **Verify backend state** after a UI action | Confirms the data really saved |

```typescript
test('edit a product', async ({ page, request }) => {
  // Arrange: create data through the API
  const created = await request.post('/api/products', { data: { name: 'Temp item' } });
  const { id } = await created.json();

  // Act and assert: use the UI
  await page.goto(`/products/${id}`);
  await page.getByLabel('Name').fill('Renamed');
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('Saved')).toBeVisible();

  // Cleanup
  await request.delete(`/api/products/${id}`);
});
```

This keeps each test independent (Lesson 2.7) and fast. Dedicated API-only tests are covered in Stage 5.

## 2.9.7 HAR files: record and replay traffic

A **HAR** file is a recording of network traffic.

```typescript
await page.routeFromHAR('recordings/shop.har', { url: '**/api/**', update: false });
```

Record once against the real backend, then replay the stored responses in later runs. Useful for stable, offline-capable tests. The recording can become outdated, so refresh it deliberately.

## 2.9.8 Network conditions

```typescript
await context.setOffline(true);        // simulate no connection
```

Delaying a mocked response is a simple way to test loading states:

```typescript
await page.route('**/api/products', async (route) => {
  await new Promise((resolve) => setTimeout(resolve, 3000));   // wait 3 seconds
  await route.continue();
});
```

(`new Promise` and `setTimeout` are part of the async story in Lesson 1.9.) This tests how the UI behaves while loading: spinners, disabled buttons, timeouts.

## 2.9.9 Debugging the network

| Tool | Use |
|---|---|
| **Trace Viewer** (Lesson 2.10) | A Network tab showing every request in the test, with status, timing and bodies |
| **`page.on('response')`** | Log traffic to the console |
| **DevTools in headed mode** | The browser's own Network tab |
| **`--debug`** | Step through while watching the page |

## 2.9.10 Common mistakes

| Mistake | Problem | Fix |
|---|---|---|
| `waitForResponse` after the click | Missed it, times out | Start waiting first |
| `page.route` after `goto` | The request already happened | Register routes first |
| Over-broad predicate (`url().includes('/api')`) | Matches the wrong call | Match the exact URL, method and status |
| Mocking everything | Tests prove nothing about the real system | Keep real E2E tests for key journeys |
| Forgetting `await` on `response.json()` | You get a Promise, not data | `await response.json()` |
| Forgetting to `fulfill`, `continue` or `abort` in a route handler | The request hangs | Always resolve the route |
| Hard-coding fake data in many tests | Duplicated and brittle | Put mocks into helpers or fixtures (Stage 3) |
| Using the UI to create all test data | Slow and flaky | Use the `request` fixture |

## Lesson 2.9 — Q&A with answers

**1. How do you wait for a specific API call to finish after a click?**
Start `page.waitForResponse(...)` with a predicate or URL pattern before the click, click, then `await` the promise (or use `Promise.all`).

**2. Why start waiting before the click?**
The response could arrive immediately. If you start listening afterwards, you may miss it and time out.

**3. How do you verify the UI sent the right data to the server?**
Use `page.waitForRequest(...)`, then check `request.method()` and `request.postDataJSON()`.

**4. What does `page.route` do?**
It intercepts requests matching a URL pattern before they reach the server, so you can fulfil them with fake data, continue them (modified or not), or abort them.

**5. How would you test an error banner for a failing API?**
Route the API URL and `fulfill` with status `500` (or `abort` the request), load the page, then assert the error message is shown.

**6. What is the difference between `route.fulfill`, `route.continue` and `route.abort`?**
`fulfill` returns a fake response. `continue` lets the real request proceed (optionally modified). `abort` makes the request fail.

**7. When should you mock, and when should you use the real backend?**
Mock for UI isolation, rare states (errors, empty data), flaky or slow dependencies and third-party services. Use the real backend for end-to-end integration, real data and critical journeys.

**8. What is the `request` fixture?**
An API client built into Playwright for making HTTP calls without a browser page: `get`, `post`, `put`, `patch`, `delete`. It uses the config's `baseURL`.

**9. Why call the API inside a UI test?**
To arrange data and clean up quickly, to log in without the UI, and to verify backend state. It makes tests faster and independent.

**10. What does `response.ok()` check?**
That the status code is in the 200 to 299 range.

**11. Why does `response.json()` need `await`?**
Reading and parsing the body is asynchronous, so it returns a Promise.

**12. What is a HAR file?**
A recording of network traffic. Playwright can replay stored responses from it with `routeFromHAR`.

**13. How would you test a loading spinner?**
Route the API call, delay it (for example 3 seconds) before continuing, and assert the spinner is visible and then disappears.

**14. What is the difference between `page.route` and `context.route`?**
`page.route` applies to one page. `context.route` applies to every page in the context.

**15. How can you catch JavaScript errors in the page during a test?**
Listen to `page.on('pageerror', ...)` (and `console` for error messages), and fail the test if one occurs.

## Lesson 2.9 — Practice

1. Write the code to click "Save" and wait for a `POST` to `/api/items` that returns `201`, then check the response JSON has an `id`.
2. Mock `/api/products` to return an empty array, load `/shop`, and assert "No products found" is visible.
3. Mock the same endpoint with a `500` status and assert the error message.
4. Write a test using the `request` fixture that creates an item with `POST`, then fetches it with `GET` and compares the name.
5. Explain why registering `page.route` after `page.goto('/shop')` may not work.
6. Write code that logs every failed request in a test.
7. Explain when you would not use mocking for a checkout test.

**Suggested answers**

1.
```typescript
const responsePromise = page.waitForResponse(
  (r) => r.url().includes('/api/items') && r.request().method() === 'POST' && r.status() === 201
);
await page.getByRole('button', { name: 'Save' }).click();
const response = await responsePromise;
expect((await response.json()).id).toBeDefined();
```
2.
```typescript
await page.route('**/api/products', (route) =>
  route.fulfill({ status: 200, contentType: 'application/json', body: '[]' })
);
await page.goto('/shop');
await expect(page.getByText('No products found')).toBeVisible();
```
3. Same as above with `route.fulfill({ status: 500, body: 'error' })` and an assertion on the error message.
4.
```typescript
test('create and read an item', async ({ request }) => {
  const created = await request.post('/api/items', { data: { name: 'Pen' } });
  const { id } = await created.json();
  const fetched = await request.get(`/api/items/${id}`);
  expect((await fetched.json()).name).toBe('Pen');
});
```
5. The navigation may already have triggered the request before the route was registered, so the real server is called. Register routes first.
6. `page.on('requestfailed', (r) => console.log('FAILED', r.url()));`
7. A checkout test should verify real integration (cart, payment, order creation), so mock only third-party pieces like the payment provider if needed. Mocking the whole backend would prove nothing about the real system.

---

# Stage 2 Part 5 — Mixed review (interview style)

**1. A button opens a PDF in a new tab. How do you verify the URL?**
Listen for the `popup` event before the click, then assert on `popup.url()` or `toHaveURL`.

**2. An element inside a payment widget can't be found, though it's visible. Where do you look first?**
At whether it's in an iframe, then use `frameLocator`.

**3. How do you make a test pass reliably when the backend is slow?**
Wait for the specific response (`waitForResponse`) or a retrying assertion on the result, never a fixed sleep. For UI isolation tests, mock the endpoint.

**4. A delete confirmation uses `confirm()`. The test clicks Delete but the item stays. Why?**
Playwright auto-dismisses dialogs, which counts as Cancel. Register `page.once('dialog', d => d.accept())` before the click.

**5. How do you create test data quickly for a UI test?**
Use the `request` fixture to create records through the API, then use the UI for the behaviour under test.

**6. What does "listen first, then trigger" mean?**
Start waiting for the event or response before the action that causes it, then trigger, then await the result.

---

# Glossary

| Word | Meaning |
|------|---------|
| **Dialog** | A browser-native `alert`, `confirm` or `prompt` box |
| **`frameLocator`** | Selects an iframe so locators chain inside it |
| **HAR** | A file recording network traffic |
| **HTTP method** | `GET`, `POST`, `PUT`, `PATCH`, `DELETE`: what the request does |
| **iframe** | A web page embedded inside another page, with its own document |
| **Intercept** | Catching a request before it reaches the server |
| **Mock** | A fake response used instead of the real server's |
| **Popup** | A new tab or window opened by the page, represented as a new `Page` |
| **Predicate** | A function returning true or false, used to pick a matching response |
| **Request / response** | What the browser sends / what the server returns |
| **`request` fixture** | Playwright's built-in API client |
| **Route** | A rule that intercepts matching requests |
| **Status code** | A number describing the result of a request: 200, 404, 500 and so on |

---

# Pending work

**Stage 2 remaining:** Lesson 2.10 Debugging and reporting (next PDF, Part 6).

**TypeScript lessons (after Stage 2):** 1.9 Promises and `async`/`await`; 1.10 Modules; 1.11 Classes; 1.12 `extends`, `super`, `abstract`, `implements`; 1.13 Generics; 1.14 `interface` vs `type` and utility types; 1.15 Data; 1.16 `tsconfig` and linting.

**Later stages:** Stage 3 (project structure, POM, custom fixtures), Stage 4 (Playwright MCP), Stage 5 (interview gap closure).

---

*End of Stage 2, Part 5. Next: Part 6 — Lesson 2.10, debugging, logging and reporting, plus the Stage 2 revision.*
