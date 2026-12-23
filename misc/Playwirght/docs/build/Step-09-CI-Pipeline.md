# Step 9 - CI Pipeline (GitHub Actions + Jenkins)

**Goal:** run the suite automatically, at the right depth for each situation, with one merged report and evidence for every failure.

**Files:** `.github/workflows/playwright.yml`, `Jenkinsfile`.

**Honest status:** the workflow has not run on GitHub yet (the project is not in a git repo / has no remote). What I verified locally: YAML parses; a CI-mode shard (`CI=true`, `--grep @smoke --shard=1/3`) passed 8 tests in 4.6 s, produced a blob report and `results/junit.xml`, and `merge-reports` built an HTML report. The first real run on GitHub is the final proof.

---

## 1. Design: depth follows risk

| Trigger | What runs | Why |
|---|---|---|
| Pull request | `@smoke` only (22 tests), 3 shards | Feedback in minutes; blocks bad merges |
| Push to `main` | Full regression (91 tests), 3 shards | Catch what smoke missed before release |
| Nightly (cron 01:00) | Full + `@smoke` on Firefox and WebKit | Slow, broad checks off the critical path |
| Manual | Choose `smoke` or `full` | Reproduce / ad-hoc run |

Real-app analogy: the percentages stay (70/25/5); only the numbers change. PR = your fastest 5-10 minutes of tests, nightly = everything.

## 2. GitHub Actions - how each part earns its place

| Piece | Reason |
|---|---|
| `concurrency` + `cancel-in-progress` for PRs | New push cancels the stale run: saves minutes and runner cost |
| `permissions: contents: read` | Least privilege; tests need nothing more |
| `strategy.matrix.shard: [1,2,3]` + `--shard=N/3` | Parallel machines (Step 8: wall-clock = slowest shard) |
| `fail-fast: false` | One bad shard must not hide the results of the others |
| `npm ci` (not `npm install`) | Exact, reproducible versions from the lockfile; fails if lock is out of sync |
| `npm run typecheck` before tests | Cheapest failure first (seconds) |
| `setup-node` with `cache: npm` | Faster installs |
| `playwright install --with-deps chromium` | Only the browser needed; nightly job installs the rest |
| `timeout-minutes` | A hung run must not burn hours |
| `if: ${{ !cancelled() }}` on uploads | Reports are uploaded **even when tests fail** (that is when you need them) |
| Blob artifact per shard, `report` job with `needs: test` | Merge N blobs into one HTML report (`merge-reports`) |
| `failure-evidence` artifact (`test-results`) | Traces + screenshots of failures, kept 7 days |
| `vars.UI_URL` / `vars.API_URL` with defaults | Point the same suite at dev/staging without code changes; secrets (if any) go in `secrets.*`, never in the repo |

`CI=true` is set automatically by GitHub. Our `playwright.config.ts` reads it and switches on: `retries: 2`, `workers: 2`, `forbidOnly`, and `blob + junit + list` reporters. One config, two behaviours.

## 3. Tier selection trick

```yaml
TEST_ARGS: ${{ (github.event_name == 'pull_request' || inputs.tier == 'smoke') && '--grep @smoke' || '' }}
```

PRs and manual "smoke" runs add `--grep @smoke`; everything else adds nothing = full run. The tag taxonomy from Step 7 is what makes this one line possible.

## 4. Jenkins variant (same ideas)

| GitHub Actions | Jenkins |
|---|---|
| matrix shards | `parallel { stage('shard 1/3') ... }` |
| upload-artifact blob | `stash` / `unstash` per shard |
| merge job | final stage runs `merge-reports --reporter=html,junit` |
| artifacts | `archiveArtifacts` |
| report tab | `publishHTML` + `junit` step |
| concurrency cancel | `disableConcurrentBuilds(abortPrevious: true)` |
| cron | `triggers { cron('H 1 * * *') }` |
| runner image | official `mcr.microsoft.com/playwright:v1.65.1-noble` Docker image (browsers + OS libraries preinstalled) |

Use `try/finally` in the shard function so blobs are stashed even if tests fail.

Interview point: pipeline logic is the same in any tool: **install -> typecheck -> run sharded -> keep evidence -> merge -> publish -> gate**.

## 5. Quality gates and policy

- PR must pass `@smoke` to merge (branch protection: required check).
- `forbidOnly` in CI: a forgotten `test.only` fails the build.
- Flaky = passed on retry; the report shows it. Track flaky count weekly; do not let retries hide a trend.
- `@known-defect` tests use `test.fail`: they pass while the bug exists and **fail when the bug is fixed** - a signal to remove the marker.
- `@quarantine` tests are excluded from the gate but still run in nightly with an owner and a deadline.

## 6. Known gaps (be honest in interviews)

- Not yet run on real GitHub runners; expect first-run fixes (timeouts, runner speed).
- Shards are split by test count and were uneven locally (37 / 80 / 91 s). Tune after seeing real timings.
- The suite targets a shared public demo app. A company suite would target an owned test environment with reset/seeded data, and notifications (Slack/Teams) on failure of `main` and nightly.
- Add status badge / PR comment with failures when the repo exists.

## 7. Interview Q&A

**Q: Walk me through your CI pipeline.**
PR runs smoke on 3 shards in minutes; main runs full regression; nightly adds Firefox/WebKit. Each shard uploads a blob; a merge job builds one HTML report; failures keep traces and screenshots. Typecheck runs first as the cheapest gate.

**Q: Why `npm ci` instead of `npm install`?**
Deterministic: installs exactly the lockfile and fails on drift. `install` can change versions and make CI differ from local.

**Q: Why `fail-fast: false`?**
So all shards report. Otherwise one failure cancels the rest and you see only part of the picture.

**Q: How do you handle environments (dev/staging/prod)?**
Config via env vars/repository variables (`UI_URL`, `API_URL`), secrets in the CI secret store, same code everywhere. Tests create their own data so they do not depend on environment state.

**Q: Tests pass locally, fail in CI. Where do you look?**
Differences: workers/retries (CI=true), resources and speed, browser/OS versions, timezone/locale, env URLs and data. Download the trace artifact first; reproduce with `CI=true` locally.

**Q: How do you keep CI fast as the suite grows?**
Tiering (smoke on PR), sharding, browsers only where useful, cache dependencies, cancel stale runs, fix slow tests, rebalance shards.

**Q: How do you make sure reports exist when tests fail?**
`if: !cancelled()` (or `always()` in Jenkins) on upload/publish steps.

## 8. Next: Step 10 - reporting, quarantine policy, final metrics, and a wrap-up guide (what to say in interviews).
