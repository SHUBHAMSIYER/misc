// Purpose: print distinct error messages from the Step 10 JSON run to diagnose 47 failures.
import { readFileSync } from 'node:fs';
const r = JSON.parse(readFileSync('.agent-scripts/final-run.json', 'utf8'));
const msgs = {};
(function walk(s){ for (const sp of s.specs??[]) for (const t of sp.tests) for (const res of t.results) if (res.error) { const m = res.error.message.replace(/\u001b\[[0-9;]*m/g,'').split('\n').slice(0,3).join(' | ').slice(0,260); msgs[m]=(msgs[m]??0)+1; } for (const c of s.suites??[]) walk(c); })({suites:r.suites});
console.log(msgs);
