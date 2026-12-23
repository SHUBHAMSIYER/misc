# Step 2 — Project Skeleton, Config and Run Tiers

Goal: before any real test exists, build the structure and the **run machinery** (projects, tags,
workers, retries, env) so every later test slots into a design that already works.

---

## 1. What we built

```
config/env.ts                 environment values (URLs), overridable by env vars
playwright.config.ts          projects, parallelism, retries, reporters
tests/api/                    API tests (no browser)
tests/ui/                     UI tests (browser)
tests/e2e/                    few long journeys (later)
src/api  src/pages  src/fixtures  src/data     reusable code (filled in later steps)
package.json                  one script per run tier
tsconfig.json                 strict TypeScript, typecheck only
.gitignore                    keeps reports, results, .env out of git
```

Two skeleton tests prove the wiring (one API, one UI). They are replaced in later steps.

---

## 2. The config, decision by decision

| Setting | Value | Why |
|---------|-------|-----|
| `testDir` | `./tests` | One root; each project narrows it |
| `fullyParallel` | `true` | Tests inside a file also run in parallel. Safe **only** because tests are independent. Without it, tests in one file run in order on one worker |
| `forbidOnly` | `true` on CI | A committed `test.only` would silently skip everything else; CI fails instead |
| `retries` | `2` on CI, `0` locally | Locally a failure should be loud. On CI a retry absorbs infrastructure noise, **and a test that passes on retry is reported as flaky**, not hidden |
| `workers` | `2` on CI, default locally | Default = half the CPU cores. CI machines are small, so cap it |
| `reporter` | local: list + html. CI: blob + junit + list | HTML for people; JUnit XML for CI dashboards; blob is required to merge sharded runs |
| `trace` | `on-first-retry` | Trace only when a test already failed once: full diagnostics, low cost |
| `screenshot` | `only-on-failure` | Evidence without storing thousands of images |
| timeouts | action 15 s, navigation 30 s | Explicit, so a hang fails in seconds not minutes |

### Projects (the key idea)

A **project** is a named configuration of the same test runner.

| Project | testDir | baseURL | Browser |
|---------|---------|---------|---------|
| `api` | `tests/api` | the API | none launched |
| `ui-chromium` | `tests/ui` | the website | Chromium |
| `ui-firefox`, `ui-webkit` | `tests/ui` | the website | only when `CROSS_BROWSER=1` |

Why separate API and UI projects: different base URL, no browser needed for API (much faster
start-up), and you can run or schedule them independently.

Why cross-browser is opt-in: everyday runs stay fast, and machines without Firefox/WebKit installed
still work. The nightly job turns it on.

### Environment handling

`config/env.ts` reads `UI_URL` and `API_URL` with sensible defaults. The same code runs locally,
against the "with bugs" variant, or in CI without edits:

```powershell
$env:UI_URL = "https://with-bugs.practicesoftwaretesting.com"
$env:API_URL = "https://api-with-bugs.practicesoftwaretesting.com"
npm test
```

Rule: **no URLs or credentials hard-coded in tests.**

---

## 3. The run tiers (package.json scripts)

| Command | What it runs | When |
|---------|--------------|------|
| `npm test` | everything, all enabled projects | local full run |
| `npm run test:api` | only the `api` project | fast feedback, PR parallel job |
| `npm run test:ui` | only `ui-chromium` | UI work |
| `npm run smoke` | tests tagged `@smoke` | PR gate |
| `npm run regression` | everything except `@quarantine` | nightly |
| `npm run cross-browser` | `@smoke` on chromium + firefox + webkit | nightly |
| `npm run typecheck` | TypeScript compile check, no output | before commit / CI |
| `npm run report` | open the HTML report | after a run |

Tags are attached in the test itself:

```ts
test('products endpoint responds', { tag: ['@smoke', '@api'] }, async ({ request }) => { ... });
```

---

## 4. What we ran and measured (real results)

| Run | Result |
|-----|--------|
| `npm test` | 2 passed (API 0.9 s, UI 2.7 s) |
| `npm run test:api` | 1 passed in 2.5 s: no browser started |
| `--grep '@ui'` | only the UI test ran |
| `--workers=1` | 2 tests in **9.3 s** |
| `--workers=2` | 2 tests in **4.4 s** |

Reading: with 2 independent tests, 2 workers roughly halved the time. This is parallelism in its
simplest form; sharding (Step 8) is the same idea spread across machines.

---

## 5. Problems met and fixed (worth remembering)

1. **`moduleResolution=node10` removed in TypeScript 7.** `tsc` failed. Fixed by using
   `"module": "nodenext"` and removing the old option.
2. **PowerShell treats `@` as splatting.** `--grep @ui` failed with "argument missing".
   In PowerShell quote it: `--grep '@ui'`. Inside npm scripts (cmd) it is fine unquoted.
3. **Cross-browser needs browsers installed** (`npx playwright install firefox webkit`). It is
   opt-in so the default run does not require them.

---

## 6. Interview questions from this step

**Q1. Walk me through your Playwright config.**
`fullyParallel` true because tests are independent; `forbidOnly` on CI; retries 2 on CI and 0
locally so failures stay visible locally; workers capped on CI; reporters: HTML locally, blob + JUnit
on CI; trace on first retry and screenshot on failure; explicit timeouts; projects for API and for
each browser.

**Q2. What is a project and why use several?**
A named configuration of the runner. I use one for API (own baseURL, no browser) and one per browser
for UI, so they can be run, scheduled and scaled independently.

**Q3. Difference between `workers` and `fullyParallel`?**
Workers = how many processes run at once. `fullyParallel` = whether tests inside the same file may
be spread across workers. Without it, a file's tests run in order on a single worker.

**Q4. Why retries only on CI?**
Locally I want a failing test to fail. On CI a retry absorbs environmental noise, and Playwright
marks a pass-on-retry as flaky so it is tracked rather than hidden.

**Q5. How do you run only smoke, only API, or everything except flaky tests?**
Tags plus `--grep` / `--grep-invert`, or `--project=api`. Each is wrapped in an npm script.

**Q6. How do you run against different environments?**
Base URLs come from environment variables with defaults in one config file; nothing is hard-coded
in tests.

**Q7. How do you add cross-browser execution?**
Add Firefox and WebKit projects using `devices[...]`, gate them behind a flag so normal runs stay
fast, and run `@smoke` across browsers nightly.

**Q8. How would you speed up a slow suite?**
Make tests independent, move rules down to API tests, raise workers, then shard across machines and
merge blob reports.
