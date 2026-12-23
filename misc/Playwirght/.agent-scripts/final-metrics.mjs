// Purpose: Step 10 - turn Playwright's JSON report into final suite metrics
//          (counts per project/tier, status, flaky, slowest tests, time per project).
// Triggered by: user request "next" (Step 10 - reporting and final metrics).
import { readFileSync } from 'node:fs';

const report = JSON.parse(readFileSync('.agent-scripts/final-run.json', 'utf8'));
const rows = [];

function walk(suite, file) {
  for (const spec of suite.specs ?? []) {
    for (const t of spec.tests) {
      const results = t.results ?? [];
      rows.push({
        project: t.projectName,
        title: `${suite.title ? suite.title + ' > ' : ''}${spec.title}`,
        file: spec.file,
        status: t.status, // expected | unexpected | flaky | skipped
        retries: results.length - 1,
        ms: results.reduce((s, r) => s + r.duration, 0),
        tags: spec.tags ?? [],
      });
    }
  }
  for (const s of suite.suites ?? []) walk(s, file);
}
for (const s of report.suites) walk(s, s.file);

const by = (key) => rows.reduce((m, r) => ((m[r[key]] = (m[r[key]] ?? 0) + 1), m), {});
console.log('total tests:', rows.length);
console.log('by project:', by('project'));
console.log('by status:', by('status'));
console.log('wall clock (s):', (report.stats.duration / 1000).toFixed(1));
console.log('sum of test time (s):', (rows.reduce((s, r) => s + r.ms, 0) / 1000).toFixed(1));

const perProject = {};
for (const r of rows) perProject[r.project] = (perProject[r.project] ?? 0) + r.ms;
console.log('test time per project (s):', Object.fromEntries(Object.entries(perProject).map(([k, v]) => [k, +(v / 1000).toFixed(1)])));

const tierCount = { smoke: 0, regression: 0 };
for (const r of rows) {
  if (r.tags.includes('smoke')) tierCount.smoke++;
  if (r.tags.includes('regression')) tierCount.regression++;
}
console.log('tiers:', tierCount);

console.log('\nslowest 8:');
for (const r of [...rows].sort((a, b) => b.ms - a.ms).slice(0, 8)) {
  console.log(`${(r.ms / 1000).toFixed(1).padStart(5)}s  [${r.project}] ${r.title.slice(0, 90)}`);
}
console.log('\nmedian test time per project (s):');
for (const p of Object.keys(perProject)) {
  const v = rows.filter((r) => r.project === p).map((r) => r.ms).sort((a, b) => a - b);
  console.log(`  ${p}: ${(v[Math.floor(v.length / 2)] / 1000).toFixed(2)}`);
}
const flaky = rows.filter((r) => r.status === 'flaky' || r.retries > 0);
console.log('\nflaky / retried:', flaky.length, flaky.map((f) => f.title));
