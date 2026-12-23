# SDET Learning Program: Playwright, TypeScript, MCP & Framework Design

**Audience:** Engineer building toward **~5 years SDET** depth — design, implement, debug, maintain, and explain test automation at team/CI scale.

**Practice site:** [Test Automation Playground](https://playground.qatools.dev/) (Shop, Clinic, widgets, online IDE).

**Workspace:** `Playwirght` — Page Object Model (POM), fixtures, config, tests.

---

## 1. Program goals

By the end of this program you should be able to:

| Skill | Outcome |
|-------|---------|
| **TypeScript** | Read and write test code with types, interfaces, enums, generics basics, and strict async patterns. |
| **Playwright Test** | Author stable UI tests using role-first locators, auto-waiting, fixtures, and parallel execution. |
| **MCP + Cursor** | Use Playwright MCP to explore UI, discover locators, and translate flows into maintainable POM code. |
| **Framework (POM)** | Separate pages, tests, fixtures, data, and config; extend `test` for reusable context. |
| **SDET craft** | Diagnose flakes, use traces/screenshots, integrate CI, discuss trade-offs in interviews. |

---

## 2. Technology stack (how the pieces fit)

```
┌─────────────────────────────────────────────────────────────┐
│  You: specs + page objects + fixtures (TypeScript)            │
└───────────────────────────┬─────────────────────────────────┘
                            │ transpile / run
┌───────────────────────────▼─────────────────────────────────┐
│  Playwright Test runner (@playwright/test)                    │
│  — config, projects, reporters, parallel workers              │
└───────────────────────────┬─────────────────────────────────┘
                            │ CDP
┌───────────────────────────▼─────────────────────────────────┐
│  Browser (Chromium / Firefox / WebKit)                        │
└─────────────────────────────────────────────────────────────┘

Parallel lane (Cursor Agent):
┌─────────────────────────────────────────────────────────────┐
│  Playwright MCP → real browser → accessibility snapshots      │
│  (explore, record, debug — not a substitute for CI tests)     │
└─────────────────────────────────────────────────────────────┘
```

**TypeScript** adds compile-time safety on top of JavaScript. **Playwright** owns browser automation. **MCP** helps the agent (and you) explore faster. **Your repo** owns regression and CI.

---

## 3. TypeScript essentials for test automation

### 3.1 What to learn (not full app dev)

- Types: `string`, `number`, `boolean`, `void`, unions (`'chromium' | 'firefox'`), optional `?`
- Interfaces for test data: `interface User { email: string; password: string }`
- Classes for page objects: `constructor(private readonly page: Page)`
- `async` functions returning `Promise<void>` or `Promise<ShopPage>` (fluent navigation)
- Imports/exports, `readonly` locators
- Avoid `any`; use `unknown` + narrowing when parsing JSON

### 3.2 Async / await (non-negotiable)

Almost every Playwright call is asynchronous.

```typescript
// Always in async test or page method:
await page.goto('/shop');
await page.getByRole('button', { name: 'Sign in' }).click();
await expect(page.getByRole('heading')).toBeVisible();
```

**Rules:**

- Missing `await` → race conditions and flaky or false-green tests.
- Do not use arbitrary `sleep`; rely on Playwright auto-wait and web-first assertions.
- `test.beforeEach` / `test.afterEach` can be `async`.
- Parallel workers: do not share mutable global state between tests.

### 3.3 Mental model for SDET interviews

- **Promises** = future completion; **await** = pause until settled in an async function.
- Playwright **retries** actions and assertions until timeout — that is intentional stability.

---

## 4. Playwright locator strategy (role-first)

Priority (Playwright team + accessibility alignment):

1. `getByRole(role, { name })` — button, link, textbox, heading, checkbox, …
2. `getByLabel` — forms
3. `getByPlaceholder`, `getByText`, `getByAltText`, `getByTitle`
4. `getByTestId` — `data-testid` when app supports it
5. CSS / XPath — last resort (playground has dedicated pages to practice)

**Strict mode:** locator must match exactly one element.

**Common actions:**

| Action | API |
|--------|-----|
| Click | `locator.click()` |
| Fill | `locator.fill('value')` |
| Type slowly | `locator.pressSequentially('x')` |
| Check box | `locator.check()` / `uncheck()` |
| Select | `locator.selectOption('v')` |
| Upload | `locator.setInputFiles(path)` |
| Assert visible | `await expect(locator).toBeVisible()` |
| Assert URL | `await expect(page).toHaveURL(/pattern/)` |

**5-year SDET talking point:** Role locators survive restyling better than XPath; they mirror what assistive tech sees and what MCP snapshots expose.

---

## 5. Page Object Model (POM) layout

```
playwright-pom/
├── playwright.config.ts
├── package.json
├── tsconfig.json
├── .env.example
├── fixtures/
│   └── test-base.ts          # test.extend — inject pages / auth
├── pages/
│   ├── BasePage.ts
│   ├── playground/
│   │   ├── HomePage.ts
│   │   ├── ShopPage.ts
│   │   └── ClinicPage.ts
│   └── components/           # optional: Header, Nav
├── tests/
│   └── playground/
│       └── *.spec.ts
├── data/
│   └── users.ts
└── utils/                    # sparingly — prefer built-in waits
```

**Conventions:**

- **Pages:** locators + actions; minimal or no assertions (team choice).
- **Tests:** arrange → act → assert; one clear behavior per test where possible.
- **Fixtures:** logged-in user, `storageState`, API seeding.
- **Config:** `baseURL`, timeouts, projects, reporters, trace on retry.

---

## 6. Playwright MCP in Cursor

### 6.1 What MCP is

**Model Context Protocol:** Cursor calls tools on a local **Playwright MCP** server (`npx @playwright/mcp`). The server drives a browser and returns **accessibility snapshots** (structured tree), not pixels by default.

### 6.2 Typical MCP tools (learning map)

| MCP tool | Test equivalent |
|----------|-----------------|
| `browser_navigate` | `page.goto()` |
| `browser_snapshot` | Inspector a11y tree |
| `browser_click` / `browser_type` | `click()` / `fill()` |
| `browser_wait_for` | `expect(...).toBeVisible()` |
| `browser_start_recording` | Codegen-style snippets |

### 6.3 Workflow (professional)

1. **Explore** with MCP on playground.
2. **Record** or codegen → starter locators.
3. **Refactor** into POM with `getByRole`.
4. **Commit** tests; MCP is not your CI gate.

### 6.4 This machine (setup summary)

- Portable Node on PATH + `.cursor/mcp.json` with explicit `npx.cmd` path.
- `--allowed-hosts` for external URLs (playground).
- Restart Cursor after MCP config changes.

---

## 7. Curriculum by phase (6–8 weeks, interview depth)

### Phase 0 — Environment (Week 0)

- [x] Playwright MCP connected in Cursor
- [ ] `npm init playwright@latest` (TypeScript, HTML reporter)
- [ ] First green test: playground home title or heading

### Phase 1 — Locators & assertions (Week 1)

- **Playground:** home, simple widgets
- **Topics:** `getByRole`, `expect`, soft vs hard assert, test.describe, tags
- **Deliverable:** `HomePage` + 3 specs

### Phase 2 — Forms, dialogs, navigation (Week 2)

- **Topics:** `fill`, `selectOption`, dialog handler `page.on('dialog')`, new tab / `Promise.all` with popup
- **Deliverable:** widget-focused page objects

### Phase 3 — Auth & state (Week 3)

- **Playground Shop:** login, session
- **Topics:** `storageState`, setup project in config, secrets via env not git
- **Deliverable:** `authenticatedShop` fixture

### Phase 4 — Clinic + data-driven tests (Week 4)

- **Topics:** parameterised tests, fixtures for data, component objects
- **Deliverable:** data table in `data/` + 2 spec files

### Phase 5 — “Bad” locators on purpose (Week 5)

- **Playground:** CSS/XPath exercises
- **Compare** flake rate vs role-based tests — interview story

### Phase 6 — CI & observability (Week 6)

- **Topics:** GitHub Actions / Azure Pipelines, `trace: 'on-first-retry'`, HTML report, shards, `retries` in CI
- **Deliverable:** pipeline running `npx playwright test`

### Phase 7 — SDET breadth (ongoing)

- API tests with `request` fixture (same config)
- Visual regression basics (`toHaveScreenshot`) — when to use / not use
- Accessibility: `@axe-core/playwright` intro
- Performance smoke: not full perf eng — know what Playwright does *not* solve

---

## 8. What a “5-year SDET” is expected to know

### 8.1 Test design

- Equivalence partitioning, boundaries, negative paths, risk-based prioritisation
- Test pyramid: unit vs integration vs E2E — cost of UI tests
- When to automate vs not; maintenance cost language

### 8.2 Framework design

- POM / Screenplay / facade patterns — why separation matters
- DRY vs duplication in tests (some duplication is OK for readability)
- Factory/builders for test data; avoiding shared mutable state
- Environment config: dev/stage/prod URLs, feature flags

### 8.3 Stability & debugging

- Flake categories: timing, data, environment, locator brittleness
- **Trace viewer**, screenshots, video, HAR (when enabled)
- `debug()` / `--headed` / Playwright Inspector
- Quarantine policy for flaky tests

### 8.4 Execution at scale

- Parallelism: workers, fullyParallel, serial suites when needed
- Sharding for CI time
- Browser matrix (chromium-first, then firefox/webkit if required)
- Test impact: tagging (`@smoke`, `@regression`)

### 8.5 Beyond UI (expected in senior conversations)

- Contract/API testing basics (REST status, schema, auth headers)
- Mocking with `page.route()` or MSW — when to mock network
- DB / message queues — usually test hooks or APIs, not UI
- Security awareness: no secrets in repo, `.env`, vault patterns

### 8.6 Collaboration

- PR review of tests (readability, independence, locator quality)
- Living documentation: naming tests as behaviour
- Reporting for stakeholders (pass rate trends, not vanity metrics)

### 8.7 Interview depth examples

- “How do you handle a flaky login test?” → trace, storageState, remove cross-test deps, isolate data.
- “Why getByRole over CSS?” → resilience, a11y, MCP alignment.
- “How would you structure a new product suite?” → POM folders, fixtures, smoke vs full, CI stages.

---

## 9. Key Playwright config concepts

```typescript
// Illustrative — tune for your project
export default defineConfig({
  testDir: './tests',
  fullyParallel: true,
  retries: process.env.CI ? 2 : 0,
  use: {
    baseURL: 'https://playground.qatools.dev',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    actionTimeout: 15_000,
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
});
```

**Know:** `test.use`, project-level overrides, `globalSetup` / `globalTeardown`, `workers`, reporters (`html`, `list`, `junit` for CI).

---

## 10. Commands cheat sheet

```bash
npx playwright test
npx playwright test --headed
npx playwright test --ui
npx playwright test --grep @smoke
npx playwright codegen https://playground.qatools.dev/
npx playwright show-report
npx playwright show-trace trace.zip
```

---

## 11. Next actions in this repo

1. Scaffold POM folders and `playwright.config.ts` with playground `baseURL`.
2. Implement `HomePage` + first spec (MCP optional for locator discovery).
3. Add Shop login + `storageState` fixture.
4. Add CI workflow file when tests are stable.

---

## 12. References

- [Playwright Docs](https://playwright.dev/docs/intro)
- [Playwright MCP](https://github.com/microsoft/playwright-mcp)
- [Test Automation Playground](https://playground.qatools.dev/)
- [Best Practices — locators](https://playwright.dev/docs/locators)
- [Fixtures](https://playwright.dev/docs/test-fixtures)
- [Authentication](https://playwright.dev/docs/auth)

---

*Document generated for personal SDET training — Playwright + TypeScript + MCP + POM on playground.qatools.dev.*