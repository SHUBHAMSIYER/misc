# Step 8 - Run Strategy: Parallelism, Retries, Sharding, Multi-Browser

**Goal:** decide *how* the suite runs (speed vs. stability vs. cost) using measurements, not opinions.

**Result:** full suite (91 tests) takes **339 s on 1 worker, 58 s on 8**; sharding 3-way merges back into one report; smoke passes on Chromium, Firefox and WebKit. Measuring also exposed a real race in the app's checkout form, now handled.

---

## 1. Four dials, four different problems

| Dial | Solves | Costs | Our setting |
|---|---|---|---|
| **Workers** (parallel on one machine) | wall-clock time | CPU, shared-data collisions | local: auto; CI: 2 |
| **Sharding** (split across machines) | time beyond one machine | more CI jobs, report merging | CI matrix N shards |
| **Retries** | environment noise | hides flakiness if overused | CI: 2, local: 0 |
| **Browsers** | browser-specific bugs | x2-x3 run time | only `@smoke` on Firefox/WebKit |

## 2. Measured: worker scaling (api + ui-chromium, 89 tests)

| Workers | Time | Speed-up vs 1 | Result |
|---|---|---|---|
| 1 | 339 s (5.6 min) | 1.0x | 89 passed |
| 2 | 175 s | 1.9x | 89 passed |
| 4 | 96 s | 3.5x | 2 failed, 87 passed (*) |
| 8 | 58 s | 5.9x | 89 passed |

Reading it:
- Near-linear up to 4, then diminishing (4 -> 8 gives 1.7x, not 2x): shared remote backend + fixed setup cost per test.
- (*) The 2 failures at 4 workers were not captured at the time. A re-run reproduced one of them (the checkout 422 below). Lesson: **always save the run output** (`> file`), a failure you cannot reread is wasted evidence.
- Parallel runs only work because every test creates its own data (Steps 3-6). Shared data = failures at higher worker counts.

## 3. Measured: sharding (3 shards, 2 workers each, 91 tests)

| Shard | Time |
|---|---|
| 1/3 | 37 s |
| 2/3 | 80 s |
| 3/3 | 91 s |
| merge-reports | 2.4 s -> **91 passed** in one report |

- If shards run on 3 machines at once, wall-clock = slowest shard = **91 s**, vs 175 s for one machine with 2 workers (1.9x).
- **Imbalance:** shard 3 is 2.5x slower than shard 1. Playwright splits by test *count*; UI/E2E tests cost more than API tests. Fixes: more shards than machines, `fullyParallel`, or split API and UI into separate jobs.
- Mechanics: each shard job uses blob reporter (`--reporter=blob`), uploads its `blob-report` folder as an artifact; a final job downloads all and runs `npx playwright merge-reports --reporter=html ./all-blobs`.
- Gotcha I hit: running shards one after another on the same folder **overwrites** the blob (merge showed 29 tests, not 91). In CI each shard is a separate job so this does not happen; locally use `PLAYWRIGHT_BLOB_OUTPUT_DIR` per shard.

## 4. Measured: cross-browser smoke (7 UI `@smoke` tests)

| Browser | Time | Result |
|---|---|---|
| Chromium | 17.5 s | 7 passed |
| Firefox | 24.4 s | 7 passed |
| WebKit | 19.1 s | 7 passed |

Policy: all tests on Chromium (where most users are); `@smoke` on all three, nightly or per release. API tests are browser-independent - never run them x3.

## 5. Retries - policy, not a fix

- CI: `retries: 2`; local: 0 (a local failure should be loud).
- A test that fails then passes is reported **flaky**, not passed. Track the flaky count per week; a rising number means debt.
- `trace: 'on-first-retry'` means the first retry records a trace - evidence without slowing normal runs.
- Retries are for *environment noise* (shared demo backend). They must never be the answer to a test bug.

## 6. The checkout race (found only by parallel stress)

Symptom: order sometimes rejected, HTTP 422 "city does not belong to the selected country", or postcode field showing the old value.

Investigation (each step ruled something out):
1. API-only probe: 26 concurrent orders with the same valid address -> **all 201**. So the backend is fine under load.
2. Lookup API is deterministic (same answer 8 times).
3. Logging browser requests showed the app first looks up the **profile address** (`1234AA`), because the billing form is **prefilled from the user's saved profile**.
4. Stress runs showed the postcode field sometimes **reverts to `1234AA`** after we typed `1012AB`: the prefill lands in stages, even after our typing.

Fix: retry the whole fill-and-verify block with `expect(async () => {...}).toPass()`, and compare form fields against the actual lookup response. Result: **40/40** on checkout tests at 6 workers (`--repeat-each=8`), full suite 91/91.

Lessons:
- Prove or rule out the backend first (API probe) before blaming the UI.
- A plain "wait until not empty" is wrong when the field is *prefilled*: it passes on the old value.
- `toPass` is the right tool for a form that settles in unknown stages; use it sparingly.
- Candidate app defect: prefill overwriting user input (late response wins). Add to triage list.

## 7. CI projection (built in Step 9)

- PR: `@smoke` only, API + UI Chromium, 2 shards, ~1-2 min.
- Merge to main: full regression, 3-4 shards, merge reports, publish HTML.
- Nightly: `@smoke` on Firefox + WebKit, plus E2E.

## 8. Interview Q&A

**Q: How did you decide the number of workers?**
Measured 1/2/4/8: speed-up was near-linear to 4 and flattened after. I pick the point where gains drop, and cap CI at the runner's cores.

**Q: Tests pass at 1 worker, fail at 4. What is it?**
Shared state or timing. Check shared test data, ordering assumptions, and races in the app. I reproduce with `--workers=4 --repeat-each=N` and save the output.

**Q: Workers vs shards?**
Workers = parallel on one machine; shards = split the test list across machines. Use shards when one machine's cores are not enough; merge blobs afterward.

**Q: Why not run everything on three browsers?**
Cost x3 for little gain. Run the full suite on the main browser, smoke on others; API tests are browser-independent.

**Q: What do you do about a flaky test?**
Classify (data, timing, environment, real bug), find root cause with trace, fix the helper. Retries only as a safety net; quarantine with owner and deadline if it cannot be fixed.

**Q: Your shards are uneven. Fix?**
Split by cost, not count: separate API and UI jobs, or more shards than machines; check the slowest shard because it sets total time.

## 9. Next: Step 9 - CI pipeline (GitHub Actions with sharded matrix + merged report; Jenkins variant).
