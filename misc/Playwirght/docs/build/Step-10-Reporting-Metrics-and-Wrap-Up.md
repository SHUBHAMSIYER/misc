# Step 10 - Reporting, Quarantine Policy, Final Metrics, and How to Talk About It

**Goal:** close the build: measure the finished framework, define how failures are handled over time, and turn the 10 steps into an interview story.

---

## 1. Final measured metrics (full suite, 4 workers, JSON reporter)

| Metric | Value |
|---|---|
| Tests | **91** (API 68, UI 21, E2E 2) |
| Split | 75% / 23% / 2% (target 70 / 25 / 5) |
| Result | **91 expected, 0 unexpected, 0 flaky, 0 retried** |
| Wall clock (4 workers) | **100 s** |
| Sum of test time | 314 s -> 3.1x parallel gain on 4 workers |
| Smoke tier | 22 tests (all layers) ~36 s |
| Median test time | API 2.4 s, UI 6.1 s, E2E 16.5 s |
| Test time by layer | API 164 s, UI 123 s, E2E 27 s |
| Known defects tracked | 8 (7 API + 1 UI, via `test.fail`) |

**Cost vs. value per layer**

| Layer | Share of tests | Share of run time | Cost per test (median) |
|---|---|---|---|
| API | 75% | 52% | 2.4 s |
| UI | 23% | 39% | 6.1 s |
| E2E | 2% | 9% | 16.5 s |

Reading it: an E2E test costs ~7x an API test. That is the whole argument for the pyramid, now with our own numbers. Say them in interviews.

Note: "expected: 91" includes the 8 known-defect tests, which are *expected to fail* today. When a defect is fixed, its test turns red and tells you to remove the marker.

## 2. Reporting - what each audience needs

| Audience | Gets | Where |
|---|---|---|
| Developer (local) | list output + HTML report with traces/screenshots | `npm run report` |
| Developer (PR) | pass/fail of required check, link to merged HTML report, trace of failure | CI artifacts |
| QA lead | trends: pass rate, flaky count, duration, known defects | JSON/JUnit -> dashboard |
| Management | release gate: green/red, number of open known defects | CI status + weekly summary |

How the framework supports this: HTML (human), JUnit (CI test tab), blob (merge across shards), JSON (metrics - used in this step), `test.step` names for readable failure location, tags for slicing results.

## 3. Quarantine policy

A quarantined test is a **loan**, not a deletion.

1. **When:** a test fails intermittently and the cause is not found within a short time-box (e.g. 1 day), and it blocks others.
2. **How:** add tag `@quarantine` (excluded from `npm run regression` and the PR gate); open a ticket.
3. **Required:** owner, ticket id, root-cause hypothesis, deadline (e.g. 2 weeks) - written in a comment above the test.
4. **Keep running:** `npm run quarantine` runs them in nightly so the evidence keeps growing.
5. **Exit:** fix and un-tag, or delete if the test has no value. Never leave it forever.
6. **Budget:** if quarantined tests exceed ~2-3% of the suite, stop adding features and clean up.

Distinguish three things:

| Kind | Marker | Meaning |
|---|---|---|
| Flaky test | `@quarantine` | *Our test* is unreliable - fix the test |
| Known defect | `@known-defect` + `test.fail` | *The app* is wrong - tracked until fixed |
| Environment issue | retry / re-run, note it | Shared backend noise - watch the trend |

## 4. Defect and risk register (from the build)

Candidate app defects found while building (to triage with the product owner, none asserted unless marked):

- 7 API defects asserted as `@known-defect` (see `known-defects.api.spec.ts`: DEF-1..DEF-6; DEF-6 covers two fields, so 7 tests).
- UI-DEF-1: a 500 from the products API leaves a blank page with no message (asserted).
- SEARCH-1: some multi-word searches return nothing ("Tape Measure 5m", "Claw Hammer with").
- Cart line price shows undiscounted price while total shows the eco discount.
- Billing form prefill can overwrite user input (late response wins).
- Stray test brand "x" left on the shared demo app by an early probe.

## 5. Environment notes (own your tooling)

- Browsers are installed per session path; if a run shows `Executable doesn't exist ... chromium`, run `npx playwright install chromium`. In the final measured run this caused 23 UI/E2E failures and a first misleading result (47 failed). The cause was visible in the JSON report error messages, which is why we read errors before reacting. In CI use the official Playwright image or `install --with-deps`.
- Remote shared demo backend: a transient burst of 15 s API timeouts appeared in one run and did not recur (register calls then took ~1 s). Retries (CI) and trend tracking are the right response; do not raise timeouts blindly.

## 6. The whole build in one page

| Step | What we built | Key idea |
|---|---|---|
| 1 | Chose the app, probed it, set strategy | Pick a target with a real backend; decide the pyramid first |
| 2 | Skeleton, config, projects, tags | Config encodes policy (retries, workers, reporters) |
| 3 | API foundation: clients + fixtures | Thin wrappers, fixtures own data |
| 4 | API depth: checkout, access control, known defects | Probe reality vs. spec; `test.fail` for bugs |
| 5 | UI foundation: POM, API-seeded sessions | Seed through API, prove through UI |
| 6 | UI depth: cart, checkout wizard, mocked network | Flakiness = shared data, hidden rules, missing waits |
| 7 | E2E journeys + tagging audit | Few, long, connected; measure the split |
| 8 | Workers, shards, browsers, retries | Measure, do not guess; stress with `--repeat-each` |
| 9 | CI: GitHub Actions + Jenkins | Depth follows risk; reports even on failure |
| 10 | Metrics, quarantine, wrap-up | Numbers and policy make it defensible |

## 7. How to tell this story in an interview (90 seconds)

"I built an API-first framework in Playwright and TypeScript for an e-commerce app. About 75% of tests are API (rules, validation, auth, pricing), 23% UI for screens and states, and a couple of E2E journeys. Tests own their data through fixtures so they run in parallel; UI tests seed sessions through the API. Tags give a smoke tier for PRs and a full regression for main; CI shards the suite and merges reports. I measured everything: 339 seconds on one worker, 100 seconds on four, an E2E test costs about seven times an API test. I stress-tested with repeat-each and found real races - shared stock, a prefilled form that overwrites input - and fixed them in helpers instead of adding sleeps. Real app bugs are tracked as known defects, not hidden."

Likely follow-ups and one-liners:

| Question | Answer in one line |
|---|---|
| Why API-first? | Cheapest, fastest, most stable layer for rules; UI only for what only UI can show |
| How did you stop flakiness? | Own data per test, waits on events, helpers fixed centrally, repeat-each to prove |
| What would you change at work? | Point at an owned test env with seeded data, add notifications, dashboard for trends |
| What did not work? | Shared stock, prefilled form race; found by stress, not by one green run |
| How do you decide what to automate? | Risk x frequency x stability; lowest layer that proves it |
| Biggest lesson | A green run proves little; repeated runs and read-the-error discipline prove a lot |

## 8. Honest limits (say them first, it builds trust)

- Targets a shared public demo app; a company suite would use an owned environment with resettable data.
- CI files are written and locally simulated but not yet run on a real runner.
- Single locale and a single data set; no visual, accessibility, performance or security scans yet.
- Unexplained 15 s API timeouts appeared once; monitored, not diagnosed further.

## 9. What to practise next (suggested)

1. Re-explain Steps 5, 6 and 8 out loud without notes (page objects + seeding, flakiness chain, scaling numbers).
2. Push the project to a repo and watch the first real CI run; fix what breaks.
3. Add one non-functional layer (accessibility with axe, or API contract/schema checks).
4. Return to the pending study track: TypeScript lessons, Playwright MCP, strategy and live-coding guide.
