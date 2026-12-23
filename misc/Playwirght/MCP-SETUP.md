# Playwright MCP — setup on this machine

## What was wrong

Cursor launches Playwright MCP with `npx @playwright/mcp@latest`. **Node.js was not on your PATH**, so the server failed immediately (`STATUS: errored`).

You already had a portable Node install:

`C:\Users\sir5\AppData\Local\node-portable\node-v22.14.0-win-x64`

## What we changed

1. **User PATH** — added the portable Node folder (new terminals and restarted Cursor can run `node` / `npx`).
2. **`C:\Users\sir5\.cursor\mcp.json`** — global MCP config with full paths to `npx.cmd` and `PATH` in `env`.
3. **`.cursor/mcp.json`** in this project — same server, plus `--allowed-hosts` for [playground.qatools.dev](https://playground.qatools.dev/).
4. **Chromium** — `npx playwright install chromium` for MCP browser automation.

## What you should do now

1. **Restart Cursor** completely (quit, reopen) so MCP reloads config and picks up the new PATH.
2. Open **Cursor Settings → MCP** (or **Features → MCP**).
3. Find **playwright** — status should be green / tools listed (e.g. `browser_navigate`, `browser_snapshot`).
4. If the **Playwright plugin** still shows an error, disable its duplicate server or ensure only one `playwright` entry is enabled.
5. In **Agent** chat, try: *“Use Playwright MCP to open https://playground.qatools.dev/ and take an accessibility snapshot.”*

## Verify locally (PowerShell)

```powershell
d:\nosave\Playwirght\.agent-scripts\verify-playwright-mcp.ps1
```

## Optional: install Node LTS system-wide

Portable Node works for MCP; for long-term dev, install [Node.js 20+ LTS](https://nodejs.org/) and ensure `node -v` works in a new terminal.