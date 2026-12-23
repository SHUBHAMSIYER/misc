# Step 4 — API Depth: Cart, Favorites, Checkout, Access Control, Known Defects

Goal: grow the API suite from 22 to **66 tests** covering the full buying flow, authorization,
and the defects that exploration uncovered, still after probing the live system first.

---

## 1. What exploration found (probes before code)

Scripts used (kept in `.agent-scripts/`): `probe-toolshop-cart-orders.ps1`,
`probe-toolshop-invoice-address.ps1`, `probe-toolshop-checkout.ps1`.

### Contract facts
| Area | Fact |
|------|------|
| Cart | Anonymous (no token). Create `201`; add item `200`; qty must be >= 1 (`422`); unknown product `422`; unknown cart `404` |
| Favorites | Token required (`401` without). Add `201`; duplicate `409` "Duplicate Entry" |
| Checkout | Token required. Address must come from **`/postcode-lookup`** (deterministic fake data). Hand-made addresses fail with 422 "city does not belong to the selected country" |
| Order | `201`, number like `INV-2026000005`, `subtotal`/`total` computed, status `AWAITING_FULFILLMENT` |
| Authorization | `/users`, `/reports/*`: `401` anonymous, `403` customer |

### Candidate defects (to triage, not yet confirmed against requirements)
| ID | Observation | Why it matters |
|----|-------------|----------------|
| DEF-1 | Out-of-stock product **can be added to a cart** via API (200) | Only the UI disables the button; business rule not enforced server-side |
| DEF-2 | Order **can be placed** for an out-of-stock product (201) | Selling stock that does not exist |
| DEF-3 | **Empty cart** can be checked out: order with total 0 (201) | Meaningless order created |
| DEF-4 | Same cart invoiced **twice** (201, 201) | Duplicate orders from a retry or double click |
| DEF-5 | Credit card with empty details returns **500** "Something went wrong" | Client input error surfaced as a server error |
| DEF-6 | `billing_state` and `billing_postal_code` are **required in the spec** but accepted when missing | Spec and implementation disagree |

Also noted: `POST /brands` returns 201 for an anonymous caller (the spec lists no security on it).
My probe accidentally created a brand named "x" on the shared demo app while checking this.
It was not deleted (I did not change shared state further); it is harmless dummy data, but it is a
reminder that **probe scripts should avoid mutating shared resources**.

---

## 2. Design decisions

1. **New wrappers** `CartsApi`, `FavoritesApi`, `InvoicesApi` (including `lookupPostcode`), same
   rule as Step 3: return raw responses.
2. **Composable fixtures** (each builds on the previous):
   `emptyCartId` -> `cartWithProduct` -> used by checkout tests;
   `billingAddress` (from the lookup) -> `buildInvoice(cartId, overrides)`;
   `inStockProduct` / `outOfStockProduct` are **found in the live catalog at run time**
   (walking the pages) instead of hard-coding ids. If no out-of-stock product exists the test is
   **skipped**, not failed.
3. **Boundary and data-driven tests**: quantity `0` and `-1`; each required billing field removed
   in turn; three payment methods in one loop.
4. **Properties over data**: totals are asserted as `price x quantity` with `toBeCloseTo`, never as
   a fixed number.
5. **Authorization matrix**: one table of admin-only endpoints; each row produces an anonymous test
   (`401`) and a customer test (`403`).
6. **Isolation checks**: carts are isolated; favorites are private to each user (a second user sees none).

---

## 3. Known-defect tests with `test.fail()`

```ts
test('DEF-3: an empty cart can be checked out', async (...) => {
  test.fail(true, 'Candidate defect: order with total 0 is created from an empty cart');
  const response = await invoicesApi.create(buildInvoice(emptyCartId), authToken);
  expect(response.status()).toBe(422);          // the CORRECT behaviour
});
```

The test asserts what the product **should** do and is marked "expected to fail".

| Situation | Result |
|-----------|--------|
| Defect exists | Test fails as expected -> reported as passed, pipeline stays green |
| Defect fixed | Test now passes -> Playwright reports "expected to fail but passed" -> run fails |
| Meaning | The fix is detected automatically; remove `test.fail`, it becomes a normal regression test |

Tagged `@known-defect` so they can be run alone (`--grep '@known-defect'`) or reported on.

Caveat to state honestly: `test.fail` also "passes" if the test fails for an unrelated reason,
so each defect test must be sanity-checked once against the real failure.

---

## 4. Debugging story (the most valuable part)

Symptom: three negative cart tests failed with **404 instead of 422**.

| Attempt | Reasoning | Outcome |
|---------|-----------|---------|
| 1 | "Maybe validation only happens on carts that already hold an item" | Moved tests to a cart with an item: **still 404**. Hypothesis wrong |
| 2 | Compare the probe script (got 422) with Playwright (got 404). Difference: the script sent `Accept: application/json` | **Root cause** |

Root cause: for a client that does not send `Accept: application/json`, this Laravel API answers a
validation failure with a **redirect**, which the client follows and lands on a 404. With the
header the API returns the proper `422` JSON.

Fix (one place, correct layer): in the `api` project config

```ts
use: { baseURL: env.apiUrl, extraHTTPHeaders: { Accept: 'application/json' } }
```

Lessons:
- Do not trust the first hypothesis; **change one variable at a time** and compare a working
  client with a failing one.
- A misleading status code (404 for a validation error) was a symptom of a **missing header**,
  not an application bug.
- Default headers belong in configuration, not repeated in every request.

---

## 5. Results (measured)

| Run | Result |
|-----|--------|
| Full API suite | **66 passed**, 7 files |
| `@smoke` | 14 tests in **8.0 s** |
| `@known-defect` only | 7 tests in **8.2 s** |
| 2 workers | **96 s** |
| 8 workers | **30.7 s** (about 3.1x faster than 2 workers) |
| `--repeat-each=2`, 8 workers (132 runs) | **132 passed in 57.6 s**, zero failures |

The repeat run is the independence proof: 132 executions in parallel, every one creating its own
users, carts and orders, with no collisions.

Note: all of these tests hit a remote shared server, so timings are dominated by network latency
(about 1 s per call), not by our code.

---

## 6. Interview questions from this step

**Q1. Tell me about a time a test failed and the cause was not the application.**
Negative cart tests returned 404 instead of 422. My first theory was wrong. I compared a working
script with the failing test and found the script sent `Accept: application/json`. Without it the
API redirected validation errors to a 404. I fixed it once in the project config.

**Q2. How do you test a checkout flow through the API?**
Create a user and token, build a cart, take a valid address from the lookup service, create the
invoice, then assert status, number format, totals, initial state, retrievability, and that it
appears in the user's order list. Then negative cases: missing fields, invalid payment method,
bad address, unknown cart, no token.

**Q3. You find a bug that is not in any requirement. What do you do?**
Check the requirement or ask the owner, because it may be intended. Write a test that asserts the
correct behaviour, mark it as a known defect so it is tracked without breaking the pipeline, and
raise an IR with steps, request and response, and impact.

**Q4. How do you handle known failing tests?**
`test.fail()` with a reason and a `@known-defect` tag. The suite stays green, the defect stays
executable, and a fix is detected automatically because the test starts passing.

**Q5. Is an HTTP 500 a bug?**
Yes when it is caused by client input we can reproduce. Here a credit card without details returned
500 where a 422 is expected. A 5xx on valid, repeatable input is a defect; a one-off 504 under load
is first an environment question.

**Q6. How do you test authorization?**
A matrix of endpoints against roles (anonymous, customer, admin) with expected `401` or `403`,
data-driven so each new endpoint is one row. Plus isolation tests: one user must not see another
user's data.

**Q7. How do you avoid hard-coding test data?**
Fixtures query the live catalog at run time for an in-stock or out-of-stock product, and skip the
test if the precondition does not exist instead of failing it.

**Q8. How do you know your API tests are independent?**
Repeat the whole suite in parallel with high worker counts. 132 parallel runs passed because every
test creates its own data.

**Q9. What belongs in a probe script and what does not?**
Reads and creation of throwaway data for a throwaway user are fine. Avoid modifying shared
resources. My probe accidentally created a stray record while checking authorization; I disclosed
it and did not make further changes to shared state.

**Q10. What did you learn about the spec versus the live system?**
The spec said some billing fields were required; the API did not enforce them. Spec examples can
also be invalid (leaked password). Always verify against the running system.
