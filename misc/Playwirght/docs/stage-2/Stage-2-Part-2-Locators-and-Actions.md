# Stage 2, Part 2 — Playwright from Zero: Locators and Actions

**Audience:** Someone who knows nothing about Playwright. TypeScript Lessons 1.1 to 1.8 are assumed. **TypeScript Lessons 1.9 to 1.16 are still pending** (Promises and `async`/`await`, modules, classes, inheritance, generics, `interface` vs `type` and utility types, data handling, `tsconfig`). Where `await` appears, this document gives the short rule; the full explanation is Lesson 1.9.

| Lesson | Topic |
|--------|-------|
| 2.3 | Locators: how to find elements |
| 2.4 | Actions: click, fill, check, select, keyboard, reading values |

Earlier: Stage 2 Part 1 covers Lessons 2.1 and 2.2. Practise on https://playground.qatools.dev/.

---

# Lesson 2.3 — Locators

A **locator** is how you tell Playwright "which element on the page do you mean?". Every click, fill and assertion starts with one. This is the core skill of UI automation, and interviewers probe it heavily.

## 2.3.1 What a locator is

```typescript
const shopLink = page.getByTestId('cta-shop');
```

`page.getByTestId(...)` does **not** search the page right now and it does **not** use `await`. It returns a **Locator**: a *recipe* for finding an element. Playwright runs the recipe **each time you use it** (click, read text, assert).

- **No `await` when creating a locator.** Only the action or assertion that follows needs `await`.
- **Locators are lazy and re-evaluated.** If the page re-renders and the element is replaced, the locator still finds the new one. This avoids the "stale element" errors that are a Selenium pain point.
- **They are tied to auto-waiting.** When you act on a locator, Playwright waits for the element to exist and be ready (Lesson 2.5).

```typescript
const button = page.getByRole('button', { name: 'Save' });   // no await: just a recipe
await button.click();                                         // await here: the real action
```

## 2.3.2 The recommended locator order

Playwright's guidance: prefer locators that match **how a user sees the page**, and fall back to technical ones only when needed.

| Priority | Locator | Finds by |
|---|---|---|
| 1 | `getByRole` | Accessibility role and name (button, link, heading, textbox...) |
| 2 | `getByLabel` | The label text of a form field |
| 3 | `getByPlaceholder` | Placeholder text of an input |
| 4 | `getByText` | Visible text |
| 5 | `getByAltText` | `alt` text of images |
| 6 | `getByTitle` | `title` attribute |
| 7 | `getByTestId` | A dedicated test attribute (`data-testid`) |
| Last resort | `page.locator(css or xpath)` | CSS selector or XPath |

**Why this order?** Users don't see CSS classes or DOM nesting. Locators based on roles and visible text survive design changes. Locators based on `div > div:nth-child(3)` break whenever someone restyles the page.

## 2.3.3 `getByRole`: the primary choice

An element's **role** is its meaning to assistive technology (screen readers): button, link, heading, textbox, checkbox, and so on. Playwright finds elements by role and, optionally, accessible name.

```typescript
page.getByRole('button', { name: 'Sign in' });
page.getByRole('link', { name: 'Shop' });
page.getByRole('heading', { name: /practise test automation/i });
page.getByRole('textbox', { name: 'Email' });
page.getByRole('checkbox', { name: 'Remember me' });
```

**Common roles:** `button`, `link`, `heading`, `textbox`, `checkbox`, `radio`, `combobox` (dropdown), `listitem`, `row`, `cell`, `table`, `dialog`, `img`, `navigation`, `tab`.

**The `name`:** the text a screen reader would announce for the element. For a button it's usually its text. For an input it's its label.

| Option | Purpose |
|---|---|
| `name` | Accessible name: a string or regex |
| `exact: true` | Name must match exactly (strings are case-insensitive substring matches by default) |
| `level: 2` | Heading level (h2) |
| `checked`, `disabled`, `expanded`, `pressed`, `selected` | Match on state |

```typescript
page.getByRole('heading', { name: 'Shop', level: 1 });
page.getByRole('button', { name: 'Save', exact: true });
page.getByRole('checkbox', { checked: true });
```

**Bonus:** if `getByRole` can't find your element, the page may have an accessibility problem. Role-based locators encourage accessible pages.

### Strings vs regex in `name`

```typescript
{ name: 'shop' }                // case-insensitive substring: matches "Shop", "Go to the shop now"
{ name: /shop/i }               // regex, case-insensitive
{ name: /^shop$/i }             // regex, exact whole text
{ name: 'Shop', exact: true }   // case-sensitive exact match
```

A regex is written between slashes. `i` after it means ignore case, `^` means start, `$` means end.

## 2.3.4 The other `getBy` methods

```typescript
page.getByLabel('Password');                 // input linked to a <label>
page.getByPlaceholder('Search products');    // by placeholder text
page.getByText('Add to cart');               // visible text
page.getByText('Welcome', { exact: true });  // exact text
page.getByAltText('Company logo');           // image alt
page.getByTitle('Close');                    // title attribute
page.getByTestId('cta-shop');                // data-testid attribute
```

- **`getByLabel`** is excellent for forms: the label is what the user reads.
- **`getByText`** can match many elements (a paragraph, its parent, etc.). Prefer `getByRole` when the element has a role, and use `getByText` for plain content.
- **`getByTestId`** looks for `data-testid="..."` by default. Your project's `cta-shop` locator is an example. You can change the attribute name in the config with `testIdAttribute`.

### Why `getByTestId` exists

Some elements have no good role or text, or the text changes by language or A/B test. Developers add `data-testid="cta-shop"` purely for tests. It is **stable** and not affected by styling or wording. The cost: it needs developer cooperation, and it doesn't test accessibility.

## 2.3.5 CSS and XPath with `page.locator()`

```typescript
page.locator('#login-button');              // CSS: id
page.locator('.product-card');              // CSS: class
page.locator('button[type="submit"]');      // CSS: attribute
page.locator('ul.menu > li:first-child');   // CSS: structure
page.locator('xpath=//div[@id="main"]');    // XPath
```

| Selector | Meaning |
|---|---|
| `#id` | element with that id |
| `.class` | element with that class |
| `tag` | element of that tag, like `button` |
| `[attr="value"]` | attribute equals value |
| `A B` | B anywhere inside A |
| `A > B` | B directly inside A |
| `A:nth-child(2)` | the 2nd child |

Use CSS or XPath **last**. They tie tests to the page's structure and styling, which change often. Sometimes they're the only option (third-party widgets, legacy pages), and interviewers expect you to know both.

Playwright also supports extras such as text selectors (`text=Sign in`), `:has-text()`, `:visible` and `>>` chaining. Prefer the built-in methods over these strings.

## 2.3.6 Strict mode: one locator, one element

If a locator matches **more than one element** and you try to act on it, Playwright throws a **strict mode violation**:

```typescript
await page.getByRole('link', { name: /shop/i }).click();
// Error: strict mode violation: getByRole('link', { name: /shop/i }) resolved to 3 elements
```

This is deliberate. Clicking "one of three" would be a guess, and tests built on guesses are flaky. You hit this earlier in our project, and fixed it with `getByTestId('cta-shop')`.

**Ways to fix it:**
1. Make the locator **more specific**: a better `name`, `exact: true`, or a role plus label.
2. **Scope it** to a region (chaining, 2.3.7).
3. **Filter** it (2.3.8).
4. Pick one on purpose: `.first()`, `.last()` or `.nth(i)` (2.3.9), only if the position is truly meaningful.

## 2.3.7 Chaining: narrowing to a region

```typescript
const nav = page.getByRole('navigation');
await nav.getByRole('link', { name: 'Shop' }).click();

const card = page.getByTestId('product-card-1');
await card.getByRole('button', { name: 'Add to cart' }).click();
```

The second locator only looks inside the first, like a person thinking "in the header, click Shop".

## 2.3.8 Filtering

```typescript
// Product card that contains the text "Backpack", then click its button
await page
  .getByTestId('product-card')
  .filter({ hasText: 'Backpack' })
  .getByRole('button', { name: 'Add to cart' })
  .click();

// A row that contains a specific button
page.getByRole('row').filter({ has: page.getByRole('button', { name: 'Delete' }) });

// Rows that do NOT contain some text
page.getByRole('row').filter({ hasNotText: 'Archived' });
```

| Filter option | Meaning |
|---|---|
| `hasText` | contains this text (string or regex) |
| `hasNotText` | does not contain this text |
| `has` | contains a descendant matching this locator |
| `hasNot` | does not contain such a descendant |

This is the standard technique for tables and lists of cards: *find the row or card first, then act inside it*.

## 2.3.9 Picking by position

```typescript
page.getByRole('listitem').first();
page.getByRole('listitem').last();
page.getByRole('listitem').nth(2);    // zero-based: the third one
```

Position is fragile if the order can change. Use it when the order **is** the point (for example, "the first search result").

## 2.3.10 Counting and looping

```typescript
const items = page.getByRole('listitem');
await expect(items).toHaveCount(5);          // assertion that retries until true

const count = await items.count();           // read the number once

for (let i = 0; i < count; i++) {
  console.log(await items.nth(i).textContent());
}

const texts = await items.allTextContents(); // array of all texts
```

- `count()` reads the number **now** and doesn't wait for the list to finish loading. Prefer `expect(...).toHaveCount(n)` when you know what you expect, because it waits.
- `textContent()` returns `string | null`, the `null` case from Lesson 1.7.

## 2.3.11 Combining conditions

```typescript
// Both conditions must hold for the same element
page.getByRole('button').and(page.getByTitle('Subscribe'));

// Either one
page.getByRole('button', { name: 'Accept' }).or(page.getByRole('button', { name: 'OK' }));
```

`or` is handy for elements that appear in two variants, such as a cookie banner with different wording.

## 2.3.12 Visibility and existence

```typescript
await expect(page.getByText('Saved')).toBeVisible();
await expect(page.getByText('Error')).toHaveCount(0);   // not present
await expect(page.getByText('Error')).toBeHidden();      // not visible
```

Avoid immediate-answer checks like `await locator.isVisible()` as test conditions, because they do **not** wait. Use an `expect` instead (Lesson 2.6).

## 2.3.13 Locators in frames and shadow DOM

- **Shadow DOM:** Playwright's CSS and role locators see through open shadow roots automatically.
- **Iframes:** you need `page.frameLocator('iframe#payment')` first (Lesson 2.8).

## 2.3.14 Choosing a locator in practice

```text
Does the element have a clear role and name (button, link, heading, textbox)?
  yes -> getByRole
Is it a form field with a label?
  yes -> getByLabel
Does it have only a placeholder?
  yes -> getByPlaceholder
Is it plain text content?
  yes -> getByText
Does it have no stable role or text, or text changes?
  yes -> getByTestId (ask developers to add one)
Nothing else works (legacy or third-party)?
  -> CSS or XPath, kept short and put in a Page Object (Stage 3)
```

## 2.3.15 Good vs bad locators

| Bad | Why | Better |
|---|---|---|
| `div > div:nth-child(3) > span` | Breaks when layout changes | `getByRole(...)` or `getByTestId(...)` |
| `.btn-primary.large` | Styling classes change | `getByRole('button', { name })` |
| `//*[@id="app"]/div[2]/button[1]` | Absolute XPath | Role or test id |
| `getByText('Submit')` when 3 matches exist | Strict mode violation | Scope it, or use `getByRole` |
| `getByText('Welcome, John')` | Depends on test data | A regex, or a stable element |
| `.nth(4)` chosen for meaning | Order changes | Filter by content |

## 2.3.16 Tools for finding locators

- **Codegen:** `npx playwright codegen https://playground.qatools.dev` opens a browser and writes the test as you click. It suggests good locators (Lesson 2.10).
- **Pick locator:** in UI mode or the Inspector, click an element to get its best locator.
- **Playwright MCP** (Stage 4): an AI agent reads the page's accessibility snapshot and chooses locators. Role-based locators work well there because that snapshot *is* the accessibility tree.

## 2.3.17 Locators in your project

From `pages/playground/HomePage.ts` (parked framework code, Stage 3):

```typescript
mainHeading = page.getByRole('heading', { name: /practise test automation/i });
shopLink    = page.getByTestId('cta-shop');
```

- First: a heading found by role, with a case-insensitive regex for the name.
- Second: a link found by test id, because a role-and-text search matched three links (the strict mode problem).
- They're stored as properties of a class. That structure is Stage 3.

## Lesson 2.3 — Q&A with answers

**1. What is a locator, and why doesn't creating one need `await`?**
A locator is a recipe for finding an element. Creating it doesn't touch the page. It's evaluated when you act on it, and the action is what needs `await`.

**2. Why are locators better than storing an element reference (like Selenium's WebElement)?**
Locators are re-evaluated every time they're used, so if the page re-renders, they still find the current element. That avoids "stale element" errors. They also auto-wait.

**3. What's the recommended locator priority?**
`getByRole` first, then `getByLabel`, `getByPlaceholder`, `getByText`, `getByAltText`, `getByTitle`, `getByTestId`, and CSS or XPath last.

**4. Why prefer `getByRole`?**
It matches how users and assistive technologies perceive the page, so it survives styling and structure changes, and it encourages accessible markup.

**5. What is the accessible name?**
The text a screen reader announces for an element: a button's text, an input's label, an image's alt text.

**6. How does `{ name: 'shop' }` differ from `{ name: 'shop', exact: true }`?**
Without `exact`, a string is a case-insensitive substring match. With `exact: true`, it must match the full text with the same case.

**7. What is a strict mode violation, and how do you fix it?**
An error thrown when a locator resolves to more than one element and you try to act on it. Fix it by being more specific, scoping with chaining, filtering, or deliberately choosing with `first()`, `last()` or `nth()`.

**8. What is `getByTestId` for, and what are its drawbacks?**
It finds elements by a dedicated `data-testid` attribute, giving stability against wording and style changes. The drawbacks: developers must add the attribute, and it doesn't check accessibility.

**9. How do you click a button inside a specific table row?**
Find the row with a filter, then chain: `page.getByRole('row').filter({ hasText: 'Alice' }).getByRole('button', { name: 'Delete' }).click()`.

**10. What is the difference between `filter({ hasText })` and `filter({ has })`?**
`hasText` checks for text inside the element. `has` checks that it contains a descendant matching another locator.

**11. Why avoid `nth()` when possible?**
It depends on order, which can change. It makes tests fragile and hard to read, so prefer filtering by content.

**12. What is the difference between `locator.count()` and `expect(locator).toHaveCount(n)`?**
`count()` reads the number once, immediately, with no waiting. `toHaveCount(n)` retries until the count matches or times out.

**13. When would you use CSS or XPath?**
As a last resort: third-party widgets, legacy pages, or elements with no role, label or test id. Keep them short and place them in a Page Object.

**14. How do `.and()` and `.or()` work?**
`.and()` requires both locators to match the same element. `.or()` matches elements from either locator, useful for variants.

**15. How can you find locators quickly?**
Codegen, the Inspector or UI mode's pick locator, and the accessibility snapshot used by Playwright MCP.

**16. Why does your project's `shopLink` use a test id instead of `getByRole('link', { name: /shop/i })`?**
That role-and-name locator matched three links, which triggered a strict mode violation. The test id points to exactly one.

## Lesson 2.3 — Practice

1. Without looking, list the seven `getBy` methods in priority order.
2. Write locators for: a button named "Add to cart"; a textbox labelled "Email"; an input with placeholder "Search"; an image with alt "Logo"; a heading level 2 called "Features".
3. Explain what happens, and how to fix it, if `getByRole('link', { name: 'Shop' })` matches 3 links.
4. Write a locator for "the Delete button in the table row that contains 'Alice'".
5. Write a locator for "the product card that contains 'Backpack'", then its price element inside it (assume `getByTestId('price')`).
6. What is the difference between `page.getByText('Shop')` and `page.getByRole('link', { name: 'Shop' })`?
7. Visit https://playground.qatools.dev/ and find a locator for three different elements using codegen. Which could you do with `getByRole`?

**Suggested answers**

1. `getByRole`, `getByLabel`, `getByPlaceholder`, `getByText`, `getByAltText`, `getByTitle`, `getByTestId`.
2.
```typescript
page.getByRole('button', { name: 'Add to cart' });
page.getByRole('textbox', { name: 'Email' });   // or getByLabel('Email')
page.getByPlaceholder('Search');
page.getByAltText('Logo');
page.getByRole('heading', { name: 'Features', level: 2 });
```
3. Strict mode violation. Fix with `exact: true`, a more specific name, scoping (`page.getByRole('navigation').getByRole('link', { name: 'Shop' })`), or a test id.
4.
```typescript
page.getByRole('row').filter({ hasText: 'Alice' }).getByRole('button', { name: 'Delete' });
```
5.
```typescript
const card = page.getByTestId('product-card').filter({ hasText: 'Backpack' });
const price = card.getByTestId('price');
```
6. `getByText('Shop')` matches any element containing that text (paragraphs, headings, links). `getByRole('link', { name: 'Shop' })` matches only links with that name, so it's more precise and meaningful.
7. Your own result. Most buttons, links, headings and fields are findable by role.

---

# Lesson 2.4 — Actions

An **action** is something a user does: click, type, tick a box, pick from a dropdown. In Playwright, actions are methods on a locator (Lesson 2.3). Every action is asynchronous, so **every action needs `await`**.

```typescript
await page.getByRole('button', { name: 'Save' }).click();
//    locator (recipe)                           action (does the work)
```

## 2.4.1 What every action does for you

Before performing an action, Playwright automatically runs **actionability checks** and waits for them to pass. For a click it checks that the element is:

1. Attached to the page
2. Visible
3. Stable (not moving or animating)
4. Able to receive events (not covered by another element)
5. Enabled

If all pass, the action happens. If they don't pass within `actionTimeout` (15 s in your config), the test fails with a clear message. This is **auto-waiting**, covered in full in Lesson 2.5. For now remember: *you don't add manual sleeps before clicking.*

## 2.4.2 Navigation actions

```typescript
await page.goto('/shop');              // open a URL (relative to baseURL)
await page.goBack();                   // browser back
await page.goForward();                // browser forward
await page.reload();                   // refresh
```

`goto` waits for the page's `load` event by default. Options exist (`waitUntil: 'domcontentloaded'`), but you rarely need them.

## 2.4.3 `click` and its variants

```typescript
await locator.click();                          // normal left click
await locator.dblclick();                       // double click
await locator.click({ button: 'right' });       // right click
await locator.click({ modifiers: ['Shift'] });  // Shift + click
await locator.click({ position: { x: 5, y: 5 } }); // click at a spot in the element
await locator.click({ force: true });           // skip actionability checks (use rarely)
await locator.click({ timeout: 5_000 });        // override the timeout for this action
```

**`force: true`** skips the checks and clicks anyway. It hides real problems (an invisible or covered button), so it should be a last resort and a code review red flag.

## 2.4.4 Typing: `fill`, `pressSequentially` and `clear`

```typescript
await page.getByLabel('Email').fill('demo@qatools.dev');   // set the value
await page.getByLabel('Email').clear();                      // empty the field
```

**`fill`** clears the field and sets the whole value at once. It is the right choice in almost every case.

**`pressSequentially`** types one character at a time, firing key events for each:

```typescript
await page.getByPlaceholder('Search').pressSequentially('shoes', { delay: 100 });
```

Use it only when the page reacts to each keystroke, for example type-ahead search suggestions.

> Older tutorials show `page.type()`. It is deprecated. Use `fill` or `pressSequentially`.

## 2.4.5 Keyboard

```typescript
await locator.press('Enter');
await locator.press('Control+A');
await locator.press('Shift+Tab');
await page.keyboard.press('Escape');         // no particular element, the page itself
await page.keyboard.type('hello');           // low-level typing
```

Key names are things like `Enter`, `Tab`, `Escape`, `ArrowDown`, `Backspace`, and combos such as `Control+C`.

## 2.4.6 Checkboxes and radio buttons

```typescript
await page.getByLabel('Remember me').check();      // tick (does nothing if already ticked)
await page.getByLabel('Remember me').uncheck();    // untick
await page.getByLabel('Remember me').setChecked(true);
await page.getByRole('radio', { name: 'Express' }).check();
```

**`check()` vs `click()`:** `check` makes sure the final state is ticked, whatever the starting state. It also verifies the state changed. A `click` on an already-ticked box would **untick** it. Prefer `check` and `uncheck`, because they express intent and are **idempotent** (running twice gives the same result).

## 2.4.7 Dropdowns: `selectOption`

For a native `<select>` element:

```typescript
await page.getByLabel('Country').selectOption('IN');                // by value
await page.getByLabel('Country').selectOption({ label: 'India' });  // by visible text
await page.getByLabel('Country').selectOption({ index: 2 });        // by position
await page.getByLabel('Tags').selectOption(['a', 'b']);             // multi-select
```

**Custom dropdowns** (built with `div`s, not `<select>`) are different: `selectOption` does not work. You click the dropdown to open it, then click the option, just as a user does:

```typescript
await page.getByRole('combobox', { name: 'Country' }).click();
await page.getByRole('option', { name: 'India' }).click();
```

Telling the two apart is a favourite interview question. Inspect the HTML: a real `<select>` takes `selectOption`.

## 2.4.8 Hover, focus and scrolling

```typescript
await locator.hover();             // mouse over, for menus and tooltips
await locator.focus();             // set keyboard focus
await locator.scrollIntoViewIfNeeded();
```

You usually **don't need to scroll manually**. Actions like `click` scroll the element into view automatically.

## 2.4.9 Drag and drop

```typescript
await source.dragTo(target);
```

If the page uses a custom drag library and `dragTo` isn't enough, use the low-level mouse: `page.mouse.move(...)`, `page.mouse.down()`, `page.mouse.up()`.

## 2.4.10 File upload

```typescript
await page.getByLabel('Upload').setInputFiles('data/photo.png');
await page.getByLabel('Upload').setInputFiles(['a.png', 'b.png']);   // several
await page.getByLabel('Upload').setInputFiles([]);                    // clear
```

This works with `<input type="file">`. Downloads and file chooser dialogs are in Lesson 2.8.

## 2.4.11 Reading values from the page

These pull information out. Most return a **Promise**, so they need `await`:

```typescript
const text   = await locator.textContent();     // string | null, includes hidden text
const inner  = await locator.innerText();       // visible text only, as rendered
const value  = await input.inputValue();        // current value of an input
const href   = await link.getAttribute('href'); // string | null
const count  = await locator.count();
const all    = await locator.allTextContents(); // string[]
const box    = await locator.boundingBox();     // position and size, or null
```

| Method | Returns | Notes |
|---|---|---|
| `textContent()` | `string \| null` | Raw text, includes hidden elements |
| `innerText()` | `string` | Text as a user sees it |
| `inputValue()` | `string` | For `input`, `textarea`, `select` |
| `getAttribute(name)` | `string \| null` | `null` if the attribute doesn't exist |

Remember Lesson 1.7: `textContent()` and `getAttribute()` can return `null`, so handle it with `?.`, `??` or an assertion.

**Important:** reading a value and then checking it manually does **not** wait:

```typescript
const text = await locator.textContent();   // reads once, right now
expect(text).toBe('Saved');                 // may fail if the page hadn't updated yet
```

Prefer an assertion that retries:

```typescript
await expect(locator).toHaveText('Saved');  // keeps checking until it passes or times out
```

Lesson 2.6 covers that distinction. It is one of the biggest causes of flaky tests.

## 2.4.12 State checks (the "is" methods)

```typescript
await locator.isVisible();
await locator.isEnabled();
await locator.isChecked();
await locator.isHidden();
```

These return `true` or `false` **immediately**, with no waiting. Use them for branching logic (like closing a popup if it appears), not for test assertions. For assertions use `expect(locator).toBeVisible()`.

## 2.4.13 Actions on the `page` itself

```typescript
await page.waitForURL('**/shop');            // wait until the URL matches
await page.waitForLoadState('networkidle');  // discouraged
await page.screenshot({ path: 'shop.png' });
await page.setViewportSize({ width: 375, height: 667 });
await page.title();                          // page title
page.url();                                  // current URL (no await)
```

`page.url()` is **synchronous** (no `await`), because the URL is already known. `page.title()` needs `await`. A quick rule: if the result has to be fetched from the browser, it's a Promise.

**Avoid `waitForTimeout`.** `await page.waitForTimeout(3000)` is a fixed sleep. It makes tests slow (waiting when unnecessary) and flaky (too short on a slow day). Wait for a condition instead: an element, a URL, a response.

## 2.4.14 Putting it together: a realistic flow

```typescript
import { test, expect } from '@playwright/test';

test('adds an item and sees it in the cart', async ({ page }) => {
  await page.goto('/shop');

  await page.getByRole('searchbox').fill('backpack');
  await page.getByRole('searchbox').press('Enter');

  const card = page.getByTestId('product-card').filter({ hasText: 'Backpack' });
  await card.getByRole('button', { name: 'Add to cart' }).click();

  await page.getByRole('link', { name: /cart/i }).click();
  await expect(page.getByRole('row').filter({ hasText: 'Backpack' })).toBeVisible();
});
```

(The role names and test ids here are illustrative. Real values come from inspecting the playground.)

Read it as a user: go to the shop, search, find the card, add to cart, open the cart, confirm the item is there. Every Playwright call has `await`. Locators are created inline without `await`, because they're just recipes.

## 2.4.15 When `await` is *not* needed

| Code | `await`? | Why |
|---|---|---|
| `page.getByRole(...)` | No | Creates a locator, doesn't touch the page |
| `locator.filter(...)`, `.first()`, `.nth()`, chaining | No | Still just building a locator |
| `locator.click()`, `fill()`, `check()` | **Yes** | Real actions |
| `locator.textContent()`, `count()`, `isVisible()` | **Yes** | Fetch from the browser |
| `expect(locator).toBeVisible()` | **Yes** | Web-first assertion that retries |
| `expect(value).toBe(...)` | No | Plain comparison of a value you already have |
| `page.url()` | No | Synchronous |

If you're unsure, hover over the call in your editor. If the type says `Promise<...>`, it needs `await`. (Lesson 1.9 covers Promises fully.)

## 2.4.16 Common mistakes

| Mistake | Problem | Fix |
|---|---|---|
| Forgetting `await` on an action | Next step runs too early | Add `await` |
| `click()` on a checkbox | Toggles unpredictably | Use `check()` / `uncheck()` |
| `selectOption` on a custom dropdown | Fails: not a `<select>` | Click to open, then click the option |
| `waitForTimeout(5000)` everywhere | Slow and still flaky | Wait for a condition |
| `force: true` to silence errors | Hides real UI problems | Find out why it isn't actionable |
| `textContent()` then `expect(...)` | No retry, race conditions | `await expect(locator).toHaveText(...)` |
| `page.type()` | Deprecated | `fill()` or `pressSequentially()` |
| `isVisible()` as an assertion | Doesn't wait | `expect(locator).toBeVisible()` |

## Lesson 2.4 — Q&A with answers

**1. What is an action in Playwright, and why does it need `await`?**
An action is a user-like operation such as `click` or `fill`, performed on a locator. It takes time and returns a Promise, so `await` makes the test wait for completion.

**2. What does Playwright check before a click?**
That the element is attached, visible, stable, able to receive events (not covered) and enabled. It waits until these hold or the timeout runs out.

**3. What is the difference between `fill` and `pressSequentially`?**
`fill` clears the field and sets the entire value at once. `pressSequentially` types one character at a time with key events, for pages that react to each keystroke.

**4. Why use `check()` instead of `click()` for a checkbox?**
`check()` guarantees the final state is ticked (and does nothing if already ticked), while `click()` toggles. It states intent and is idempotent.

**5. How do you pick from a native dropdown vs a custom one?**
Native `<select>`: `selectOption` by value, label or index. Custom dropdown: click to open it, then click the option, like a user.

**6. What does `force: true` do, and why is it risky?**
It skips actionability checks and performs the action anyway. It can hide real issues, like a covered or hidden element that a real user couldn't click.

**7. What's the difference between `textContent()` and `innerText()`?**
`textContent()` returns the raw text, including hidden elements, and can be `null`. `innerText()` returns the text as rendered and visible to a user.

**8. Why can `getAttribute('href')` give you `null`, and how do you handle it?**
If the attribute doesn't exist it returns `null`. Handle it with `?.`, `??` or an explicit check.

**9. Why avoid `isVisible()` as a test check?**
It returns instantly with the current state and doesn't wait. A page that's still loading gives a false result. Use `expect(locator).toBeVisible()`, which retries.

**10. Why avoid `page.waitForTimeout()`?**
It's a fixed sleep: slow when the app is quick, and still flaky when it's slow. Wait for a real condition instead.

**11. Which of these needs `await`: creating a locator, `click()`, `page.url()`, `expect(locator).toBeVisible()`?**
`click()` and `expect(locator).toBeVisible()` need it. Creating a locator and `page.url()` do not.

**12. How do you tell if a call needs `await`?**
Check its type in your editor: if it returns a `Promise`, you need `await`. Anything that touches the browser (actions, reads, web-first assertions) does.

**13. How do you upload a file?**
`await locator.setInputFiles('path/to/file')` on an `<input type="file">`.

**14. What's the difference between `isChecked()` and `expect(...).toBeChecked()`?**
`isChecked()` reads the state once, immediately. `toBeChecked()` retries until it's true or times out.

**15. Why is `page.type()` not recommended?**
It is deprecated. Use `fill()` for setting values and `pressSequentially()` when you need per-key typing.

## Lesson 2.4 — Practice

1. For each, decide whether `await` is needed and why: `page.getByRole('button')`, `button.click()`, `page.title()`, `page.url()`, `expect(page).toHaveURL('/')`.
2. Write the action for: fill the Email field; tick "Remember me"; select "India" in a native dropdown labelled "Country"; press Enter in a search box.
3. Explain the difference in behaviour between clicking an already-ticked checkbox with `click()` and with `check()`.
4. A dropdown labelled "Size" is built with `div` elements. Write the two steps to select "Large".
5. Rewrite this to avoid a race condition:
   ```typescript
   const t = await page.getByTestId('status').textContent();
   expect(t).toBe('Saved');
   ```
6. Why is `await page.waitForTimeout(3000)` a bad idea? What would you do instead?
7. Write a test (on paper) that opens `/shop`, adds a product to the cart and checks the cart shows it.

**Suggested answers**

1. No (locator); yes (action); yes (fetched from the browser); no (synchronous); yes (web-first assertion).
2.
```typescript
await page.getByLabel('Email').fill('demo@qatools.dev');
await page.getByLabel('Remember me').check();
await page.getByLabel('Country').selectOption({ label: 'India' });
await page.getByRole('searchbox').press('Enter');
```
3. `click()` would untick it. `check()` leaves it ticked.
4.
```typescript
await page.getByRole('combobox', { name: 'Size' }).click();
await page.getByRole('option', { name: 'Large' }).click();
```
5. `await expect(page.getByTestId('status')).toHaveText('Saved');`
6. It always waits the full time, so tests are slow, and it can still be too short on a slow day. Wait for a condition, such as an element, URL or response.
7. See Section 2.4.14.

---

# Stage 2 Part 2 — Mixed review (interview style)

**1. A test clicks a button, but it fails with "element is not visible". What do you investigate before reaching for `force: true`?**
Whether the element is genuinely hidden, covered by an overlay or modal, still animating, or in an iframe. `force` hides the real cause.

**2. Your locator matches several elements. What are your options, in order of preference?**
Make it more specific (role, name, `exact`), scope it with chaining, filter by text or child, and only then pick by position.

**3. Why does Playwright not need `findElement` calls like Selenium?**
Locators are lazy recipes evaluated on each use, with auto-waiting built into every action.

**4. A test reads text with `textContent()` and compares with `expect(text).toBe(...)`. Why is it flaky?**
It reads once without waiting. Use `await expect(locator).toHaveText(...)`, which retries.

**5. How do you decide between `getByRole` and `getByTestId`?**
Use `getByRole` when the element has a meaningful role and a stable name. Use `getByTestId` when text or role isn't stable or distinguishing.

**6. What is idempotency, and which action methods demonstrate it?**
Doing something twice gives the same result as once. `check()` and `uncheck()` are idempotent. `click()` on a toggle isn't.

---

# Glossary

| Word | Meaning |
|------|---------|
| **Accessible name** | The text a screen reader announces for an element |
| **Action** | A user-like operation on a locator: `click`, `fill`, `check` and others |
| **Actionability checks** | Conditions Playwright waits for before acting: attached, visible, stable, receiving events, enabled |
| **Chaining** | Searching inside another locator: `a.getByRole(...)` |
| **CSS selector** | A pattern selecting elements by tag, id, class or attribute |
| **`data-testid`** | An attribute added just for tests, found with `getByTestId` |
| **Filter** | Narrowing a locator by text or child content |
| **Idempotent** | Running it twice gives the same result as once |
| **Locator** | A recipe for finding an element, evaluated each time it's used |
| **Role** | An element's meaning to assistive technology: button, link, heading |
| **Strict mode violation** | Error when a locator matching several elements is used for an action |
| **Web-first assertion** | An `expect` that retries until it passes or times out |
| **XPath** | A path-style query language for finding elements |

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

*End of Stage 2, Part 2. Next: Lesson 2.5 — Auto-waiting, actionability and timeouts.*
