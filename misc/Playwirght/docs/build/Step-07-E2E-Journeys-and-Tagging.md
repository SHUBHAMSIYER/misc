# Step 7 - E2E Journeys and the Tagging Pass

**Goal:** add the last ~5% (true end-to-end journeys), then audit the whole suite against the 70 / 25 / 5 target and the tag taxonomy.

**Result:** 2 E2E journeys; suite is now **91 tests: API 68 (75%), UI 21 (23%), E2E 2 (2%)**. Smoke tier across all layers: **22 tests in 36 s**.

---

## 1. What an E2E test is (and is not)

An E2E test follows a **business journey** a real customer takes, through the real UI and the real backend, with **no seeded shortcut for the thing being proven**.

| | UI test (Step 5/6) | E2E journey (Step 7) |
|---|---|---|
| Setup | API seeds user, cart, session | Starts from nothing (registers through the UI) |
| Proves | One screen/behaviour works | The pieces connect, in order |
| Count | ~25% | ~5% or less |
| Cost | seconds | 12-16 s each, many failure points |
| On failure | points at a screen | points at "something in the journey" -> use `test.step` to locate it |

Rule: **never test a rule in E2E that a cheaper layer can test.** Pricing, validation, permissions are already in API tests. E2E only proves connection.

## 2. Journeys built (`tests/e2e/customer-journeys.e2e.spec.ts`)

1. **New customer** (`@e2e @smoke @checkout`): register (UI) -> sign in (UI) -> search -> open product -> add to cart -> checkout wizard -> confirmation -> **API check that the invoice exists for this customer**.
2. **Guest at checkout** (`@e2e @regression @checkout`): guest adds to cart -> checkout asks to sign in -> signs in -> billing -> payment -> order confirmed.

Each uses `test.step(...)` so a failure report names the stage ("register", "pay"), not just a line number.

New code: `RegisterPage` POM, `registerPage` fixture, `e2e` project in `playwright.config.ts`, `npm run test:e2e`, `CatalogPage.openProduct(name)`, `CheckoutPage.completeFromSignIn()`.

## 3. Real-world analogy

Your production app: E2E = "customer registers, orders, and the order shows in the back-office / downstream system". Exactly one or two of these per critical revenue path. Everything else lives in API/UI layers.

## 4. Tagging audit (measured with `--list --grep`)

| Project | total | @smoke | @regression | @e2e | @known-defect | @mocked | @quarantine |
|---|---|---|---|---|---|---|---|
| api | 68 | 14 | 47 | 0 | 7 | 0 | 0 |
| ui-chromium | 21 | 7 | 13 | 1 | 1 | 5 | 0 |
| e2e | 2 | 1 | 1 | 2 | 0 | 0 | 0 |

Observations:
- Every test has exactly one **tier** tag (`@smoke` or `@regression`); dimension tags (`@checkout`, `@mocked`, `@known-defect`) are extra.
- Split 75 / 23 / 2 vs target 70 / 25 / 5: close. Real systems drift too; the point is to **measure and justify**, not hit it exactly.
- `@quarantine` is empty - good. It must stay near-empty; each entry needs owner + ticket + deadline.
- Smoke tier (all layers, 1 command): `npx playwright test --grep '@smoke'` = 22 passed, 36 s.

## 5. The stress test: finding what 3 runs hide

I ran the E2E project repeatedly (`--repeat-each`) and each round exposed a different cause:

| Round | Failure | Root cause | Fix |
|---|---|---|---|
| 1 | Wrong product opened | Clicked "first card" before the filtered list loaded | `openProduct(name)` - locator that auto-waits for the right card |
| 2 | Guest journey: no confirmation | I re-implemented the two-click payment without waiting for "payment OK" (a bug already solved in `completePurchase`) | One shared method `completeFromSignIn` - **never copy flows between tests** |
| 3 | Zero search results | App search returns 0 for some multi-word queries ("Tape Measure 5m", "Claw Hammer with") though "Tape Measure" works | Search two plain words; **candidate defect SEARCH-1** |
| 4 | Order rejected: "city does not belong to country" | Continued before city autofill finished | Wait for street, city AND state |
| 5 | Wrong cart total | `hasText` is a substring match, a different product matched | Whole-name regex (allowing ECO badge) |
| 6 | 29/30 passed; 1 order 422 "city does not belong..." | Still unexplained (form-state race or backend address validation under load) | **Not fixed** - documented residual flake; CI retries=2 is the net |

Takeaways:
1. Flaky tests are mostly **your own test's assumptions** (stale list, substring match, missing wait).
2. Fix the shared helper, not the one test.
3. When you cannot prove a cause, say "unknown, 1 in 30, monitoring" - do not claim it is fixed. Track it; if it grows, quarantine with a ticket.

## 6. Candidate defects to triage

- **SEARCH-1:** product search returns no results for some multi-word queries that contain "with" or a token like "5m", while the shorter query matches.
- Line price vs total discount (from Step 6), UI-DEF-1 blank page on 500 (Step 6).
- Residual 422 on order under load (see round 6).

## 7. Interview Q&A

**Q: How many E2E tests do you have and why so few?**
Two critical journeys. They are slow and have many failure points; each business rule is tested at the cheapest layer. E2E only proves the layers connect.

**Q: What makes a test E2E vs UI?**
E2E has no seeded shortcut for the behaviour under test and crosses system boundaries (UI -> API -> data). UI tests seed state through APIs.

**Q: How do you debug a long journey failure?**
`test.step` names, trace on first retry, screenshot, error-context; then reproduce with `--repeat-each` to see if it is deterministic.

**Q: A test passes 29/30. Ship it?**
Not blindly: find the cause first. If it is the environment (shared backend), keep CI retries, tag/track it, and set a threshold for quarantine. Never hide it with a sleep.

**Q: How do you keep tags useful?**
One tier tag per test, a small fixed set of dimension tags, audit counts with `--list --grep`, and keep `@quarantine` empty-ish with owners.

**Q: How do you prove the split matches your target?**
Count tests per project with `--list`; report percentages; explain deviations.

## 8. Next: Step 8 - run strategy: parallelism, retries, sharding, multi-browser (measured).
