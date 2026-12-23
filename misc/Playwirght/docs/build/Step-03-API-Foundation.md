# Step 3 — API Foundation (the 70% layer begins)

Goal: build the reusable API layer and the first real suites (auth + catalog), **after verifying
the real contracts against the live API** rather than trusting documentation.

---

## 1. Verify first, then build (what the probe taught us)

A short script (`.agent-scripts/probe-toolshop-auth.ps1`) called the live API before any test was
written. Findings:

| Call | Result | What it taught us |
|------|--------|-------------------|
| Register with the Swagger example password | **422: "password has appeared in a data leak"** | The API checks passwords against breach data. A fixed test password will fail. Generate a random strong one |
| Register valid user | 201, returns `id`, no password | Happy path contract |
| Register same email again | **409** `{"email":[...]}` | Duplicate rule has its own status code |
| Register weak password `abc` | **422**, 4 messages (length, case, symbol, number) | Each failed rule is reported |
| Login valid | 200, `token_type=bearer`, `expires_in=300` | Token lives **5 minutes**: do not cache it long |
| Login wrong password | 401 | |
| `/users/me` without token / with token | 401 / 200 | Protected endpoint |
| Product bad id | 404 | |
| `products?between=price,1,20&sort=price` | 200, prices ascending | Filter + sort syntax confirmed |

Lesson: **documentation tells you what was intended; the live system tells you what is true.**
Two of the above (leaked-password check, 5-minute token) were not in the spec.

---

## 2. Structure built

```
src/data/userFactory.ts     builds unique, valid users (random email + strong password)
src/api/UsersApi.ts         register / login / me
src/api/ProductsApi.ts      list / get / search  (+ Product, ProductPage types)
src/fixtures/api.fixtures.ts  usersApi, productsApi, registeredUser, authToken
tests/api/auth.api.spec.ts       registration + login + session
tests/api/products.api.spec.ts   catalog
```

### Layer responsibilities

| Layer | Knows about | Does NOT know about |
|-------|-------------|---------------------|
| Test | What behaviour to check, expected status | URLs, headers, how to log in |
| Fixture | How to prepare state (create user, get token) | Assertions about behaviour |
| API wrapper | Endpoints, request shape | Which test is calling |
| Data factory | How to build valid/invalid data | Endpoints |

If an endpoint path changes, you edit **one** wrapper method, not 40 tests.

### Key design choices

1. **Wrappers return the raw response.** The same `register()` serves happy path (expect 201) and
   negative path (expect 409/422). If the wrapper asserted success, negative tests would be impossible.
2. **Fixtures create per-test data.** `registeredUser` registers a fresh user for each test, so tests
   never share state and can run fully parallel. `authToken` depends on it (fixture chaining) and is
   created fresh because tokens expire in 5 minutes.
3. **Overrides in the factory.** `buildUser({ password: 'abc' })` breaks exactly one field, so a
   failing test points at one cause.
4. **Assert properties, not data.** Products are shared and can change, so tests check shape,
   ordering, ranges, and "page 2 differs from page 1" instead of "there are 50 products".
5. **Data-driven negative tests.** One loop over `['first_name','last_name','email','password']`
   produces four tests; adding a field is one word.
6. **Security assertion.** Registration response must not contain `password`.

---

## 3. Tests built (22)

| Area | Tests | Tags |
|------|-------|------|
| Registration | create user, duplicate 409, weak password 422, 4 missing-field cases | auth |
| Login/session | valid login + token shape, wrong password 401, unknown user 401, `/me` without token 401, `/me` returns right user, tampered token 401 | auth |
| Catalog | list + pagination, product shape, page 2 differs, price filter, sort order, get by id, 404, search hit, search miss | catalog |

Tag usage: `@smoke` marks the 6 critical tests (register, login, `/me` x2, list, get-by-id).
Every test also carries `@api` and a feature tag. (`@regression` is informational here: the
`regression` script runs everything except `@quarantine`.)

---

## 4. Measured results (real)

| Run | Result |
|-----|--------|
| Full API suite, 7 workers (default) | 22 passed in **8.3 s** |
| `@smoke` only | 6 passed in **4.9 s** |
| 1 worker | 22 passed in **27.0 s** |
| 4 workers | 22 passed in **8.4 s** |
| `--repeat-each=3` (66 runs in parallel) | 66 passed in **16.9 s**, zero failures |

How to read this:
- 1 -> 4 workers: **27 s -> 8.4 s (about 3.2x)**. Going further to 7 gave no extra gain: the
  remaining time is dominated by network latency to a remote server (about 1 s per call), not CPU.
- `--repeat-each=3` is a cheap **stability / flakiness check**: if unique data and independence were
  broken, parallel duplicates would collide. They did not.
- Extrapolation (reasoning, not a promise): independent API tests at about 1 s each scale well;
  hundreds of them still fit in minutes with workers or shards.

---

## 5. Interview questions from this step

**Q1. How do you structure an API automation framework?**
Tests describe behaviour; fixtures prepare state; API wrapper classes own endpoints and request
shape; a data factory builds valid and invalid payloads. Changes to an endpoint touch one class.

**Q2. Why do wrappers return the raw response instead of the parsed body?**
So one method serves both positive and negative tests. The test chooses the expected status.

**Q3. How do you handle authentication in API tests?**
A fixture registers a fresh user and logs in to get a token per test. Tokens here expire in 5
minutes, so I do not share one across the whole run. For UI tests I would inject the token or
`storageState` instead of logging in through the screen.

**Q4. How do you keep API tests independent and parallel-safe?**
Every test creates its own data with unique values (random email, generated password) and never
relies on pre-existing records or execution order.

**Q5. How do you test a shared catalog that can change?**
Assert properties: schema, ranges, ordering, pagination behaviour. Not exact counts or names.

**Q6. What do you assert beyond the status code?**
Response shape and types, business values (right user returned), security (no password in
response), error body content (which field failed), and headers/tokens where relevant.

**Q7. What negative cases do you cover for registration?**
Duplicate, weak password (each rule), each required field missing, and later field length limits
and invalid formats. Data-driven so adding a case is one line.

**Q8. Tell me about something you found that the documentation did not say.**
The API rejects passwords found in public leaks, even the Swagger example, and tokens expire in 5
minutes. I found both by probing the live API before writing tests.

**Q9. How do you check a suite is not flaky?**
Repeat it in parallel (`--repeat-each`), watch for retries marked flaky in the report, and track
the flake rate over time.

**Q10. Why test business rules at the API layer?**
It is milliseconds per test, failures are precise, and no browser is needed. The UI then only needs
to prove it calls the API and displays the result.
