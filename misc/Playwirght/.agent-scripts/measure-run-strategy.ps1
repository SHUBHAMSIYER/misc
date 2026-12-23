# Purpose: measure run strategy for Step 8 - worker scaling, sharding (blob + merge-reports),
#          and cross-browser smoke - and write timings to .agent-scripts/measure-run-strategy-output.txt
# Triggered by: user request "next" (Step 8 - parallel / retries / sharding / multi-browser).
$ErrorActionPreference = 'Continue'
$env:PATH = "C:\Users\sir5\AppData\Local\node-portable\node-v22.14.0-win-x64;" + $env:PATH
$env:NODE_OPTIONS = '--no-warnings'
$out = Join-Path $PSScriptRoot 'measure-run-strategy-output.txt'
"" | Set-Content $out
function Log($m) { $m | Tee-Object -FilePath $out -Append }
function Run($label, $args_) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $o = & npx playwright test @args_ 2>&1 | Out-String
  $sw.Stop()
  $sum = ($o -split "`n" | Where-Object { $_ -match '^\s+\d+ (passed|failed|flaky|skipped|did not run)' } | ForEach-Object { $_.Trim() }) -join '; '
  Log ("{0,-34} {1,6:N1}s  {2}" -f $label, $sw.Elapsed.TotalSeconds, $sum)
}

Log "== A. Worker scaling, full suite minus e2e (api + ui-chromium = 89 tests)"
foreach ($w in 1, 2, 4, 8) {
  Run "workers=$w" @('--project=api', '--project=ui-chromium', "--workers=$w", '--reporter=dot')
}

Log "== B. Sharding 3 ways (api + ui-chromium, 2 workers per shard), blob reports"
Remove-Item -Recurse -Force (Join-Path (Get-Location) 'blob-report') -ErrorAction SilentlyContinue
foreach ($s in 1, 2, 3) {
  Run "shard $s/3" @('--project=api', '--project=ui-chromium', "--shard=$s/3", '--workers=2', '--reporter=blob')
}
$sw = [Diagnostics.Stopwatch]::StartNew()
& npx playwright merge-reports --reporter=list ./blob-report 2>&1 | Select-Object -Last 4 | ForEach-Object { Log "merge: $_" }
Log ("merge-reports time: {0:N1}s" -f $sw.Elapsed.TotalSeconds)

Log "== C. Cross-browser smoke (UI @smoke on chromium, firefox, webkit)"
$env:CROSS_BROWSER = '1'
foreach ($p in 'ui-chromium', 'ui-firefox', 'ui-webkit') {
  Run "smoke $p" @("--project=$p", '--grep', '@smoke', '--workers=4', '--reporter=dot')
}
Remove-Item Env:CROSS_BROWSER
Log "== done"
