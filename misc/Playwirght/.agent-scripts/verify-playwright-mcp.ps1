# Purpose: Verify Node/npx and Playwright MCP can start (user request: connect Playwright MCP).
$nodeHome = "C:\Users\sir5\AppData\Local\node-portable\node-v22.14.0-win-x64"
$env:PATH = "$nodeHome;" + $env:PATH

Write-Host "Node version:" (& "$nodeHome\node.exe" -v)
Write-Host "Playwright MCP version:"
& "$nodeHome\npx.cmd" -y @playwright/mcp@latest -V