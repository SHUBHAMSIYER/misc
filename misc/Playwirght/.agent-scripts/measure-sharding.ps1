# Purpose: Step 8 - measure sharding with one blob directory per shard (like separate CI jobs),
#          then merge-reports into one report; also one full-suite run at 4 workers after the fix.
# Triggered by: user request "next" (Step 8); first sharding run lost blobs (each run wiped blob-report).
$env:PATH = "C:\Users\sir5\AppData\Local\node-portable\node-v22.14.0-win-x64;" + $env:PATH
$env:NODE_OPTIONS = '--no-warnings'
$out = Join-Path $PSScriptRoot 'measure-sharding-output.txt'
"" | Set-Content $out
function Log($m) { $m | Tee-Object -FilePath $out -Append }
Remove-Item -Recurse -Force all-blobs -ErrorAction SilentlyContinue
New-Item -ItemType Directory all-blobs | Out-Null

Log "== Sharding 3 ways (api + ui-chromium + e2e = 91 tests), 2 workers per shard"
foreach ($s in 1, 2, 3) {
  $env:PLAYWRIGHT_BLOB_OUTPUT_DIR = "blob-shard-$s"
  Remove-Item -Recurse -Force $env:PLAYWRIGHT_BLOB_OUTPUT_DIR -ErrorAction SilentlyContinue
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $o = & npx playwright test --shard="$s/3" --workers=2 --reporter=blob 2>&1 | Out-String
  Log ("shard {0}/3: {1:N1}s" -f $s, $sw.Elapsed.TotalSeconds)
  Copy-Item "blob-shard-$s\*" all-blobs\
}
Remove-Item Env:PLAYWRIGHT_BLOB_OUTPUT_DIR
$sw = [Diagnostics.Stopwatch]::StartNew()
$m = & npx playwright merge-reports --reporter=list ./all-blobs 2>&1 | Out-String
Log ("merge-reports: {0:N1}s" -f $sw.Elapsed.TotalSeconds)
Log (($m -split "`n" | Where-Object { $_ -match '^\s+\d+ (passed|failed|flaky|skipped)' } | ForEach-Object { $_.Trim() }) -join '; ')

Log "== Full suite, 4 workers, list reporter (after billing fix)"
$sw = [Diagnostics.Stopwatch]::StartNew()
$o = & npx playwright test --workers=4 --reporter=line 2>&1 | Out-String
Log ("full suite 4 workers: {0:N1}s" -f $sw.Elapsed.TotalSeconds)
Log (($o -split "`n" | Where-Object { $_ -match '^\s+\d+ (passed|failed|flaky|skipped)' } | ForEach-Object { $_.Trim() }) -join '; ')
Log "== done"
