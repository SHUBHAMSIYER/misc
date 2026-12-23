# Step 6 - UI Depth: Cart, Checkout Wizard, Mocked Network

**Goal:** add the ~25% UI layer with depth, keep it stable, and learn what a flaky UI suite really looks like when you chase it.

**Result:** 21 UI tests (5 auth + 5 catalog + 6 cart/checkout + 5 mocked-network). Stability proof: `--repeat-each=4 --workers=4` = **84/84 passed**.

---

## 1. Principle: UI tests only cover what only the UI can prove

| Belongs in UI | Belongs in API (already done) |
|---|---|
| Wizard flow works for a human (4 steps) | Pricing rules, validation, auth rules |
| Cart shows what the server holds | Every negative case |
| Error / empty / slow states render | Data correctness |
| Cross-layer checks (UI action -> API state) | Permissions |

Everything the UI test needs as *setup* (user, session, cart, product) is created through the **API fixtures**, not through clicking. Real-app analogy: never click through registration to test the cart.

## 2. Exploration findings (probe before coding)

- Cart identity lives in **sessionStorage** (`cart_id`, `cart_quantity`) -> we can seed a cart created by API.
- Checkout is a **one-page, 4-step wizard**: cart -> sign in -> billing address -> payment.
- Payment needs **two clicks**: "Check payment", then "Confirm". Success text: "Thanks for your order".
- Empty search result shows a "no products found" message.
- When the products API returns 500, the page is **blank with no message** -> logged as **UI-DEF-1** (known defect, `test.fail`).

## 3. What was built

- `seededCart` fixture: init script writes sessionStorage once per tab (guard flag prevents re-seeding on reload).
- `signedInPage` fixture: token injected into localStorage once per tab.
- `CheckoutPage` POM: wizard steps, `completePurchase()` which **listens for the POST /invoices response before clicking Confirm** and asserts 201.
- `src/data/pricing.ts`: `expectedUnitPrice`, `expectedLineTotal` - business rule (eco products 5% off) lives in ONE place.
- `mocked-network.ui.spec.ts`: `page.route` for empty list, mocked product, 3s slow API, request observability, 500 known defect.

Tests tagged `@mocked`, `@cart`, `@checkout`, plus tier tags.

## 4. The flakiness investigation (the most valuable part)

First full run was not green. Each failure had a different root cause:

| Symptom | Root cause | Fix |
|---|---|---|
| "Out of stock" in UI | Our own orders **drain stock** of the shared product; parallel tests buy the same one | Pick a **random in-stock product** per test (max two requests) |
| Total != expected price | **Eco products get 5% off** at cart total; API list price unchanged | Pricing helper + explicit API tests for eco/regular |
| Name assertion failed | Eco products show an "ECO" badge inside the name element | `toContainText` instead of exact text |
| Order confirmation not found | Timing: asserted before server answered | `waitForResponse(POST /invoices)` first, `expect.timeout` 10s |
| Line price 247.12 vs 260.13 | Line price is **undiscounted** (3 x 86.71 = 260.13); discount appears only in the cart **total** (260.13 x 0.95 = 247.12) | Assert line = price x qty, total = `expectedLineTotal` |

Lessons:
1. Flaky is almost never "the browser is random" - it is shared data, hidden business rules, or missing waits.
2. Use `--repeat-each=N` as a flakiness probe before declaring a test stable.
3. A wrong assumption in a test is a *test bug*; an inconsistency in the app (line vs total) is a *candidate defect* - note it and triage, do not silently bend the test.

## 5. Measured results

| Run | Result |
|---|---|
| UI x3, 4 workers | 62 passed, 1 failed (line price) |
| After fix, UI x4, 4 workers | **84 passed (2.4 min)** |

## 6. Candidate defects to triage (not asserted yet)

- UI-DEF-1: 500 from products API shows blank page, no error message.
- Line price vs total discount inconsistency (display of eco discount only in total) - product owner decision.
- Stray brand "x" left on shared demo app by an earlier probe (disclosed).

## 7. Interview Q&A

**Q: How do you keep UI tests fast and stable?**
Seed state via API, use stable test ids, wait on network/response not sleeps, keep each test independent, prove with repeat-each.

**Q: Your test fails 1 in 20 runs. What do you do?**
Reproduce with `--repeat-each` and trace; classify: data collision, timing, environment, or real bug. Fix root cause; quarantine (`@quarantine`) only with ticket + owner + deadline.

**Q: Why mock the network in UI tests?**
To reach states you cannot create reliably (500, empty, slow) and test the UI's reaction in isolation. Mocked tests do not prove the backend - keep a few real E2E too.

**Q: Where do business rules live in test code?**
In one helper (`pricing.ts`) so a rule change is one edit, not fifty.

**Q: UI assertion vs API assertion for an order?**
UI proves the user saw success; API proves the order exists with the right total. Do both in the few cross-layer tests.

## 8. Next: Step 7 - E2E journeys + tagging pass (the ~5%).
