# Network egress inventory — shared brief (2026-12-03)

Repo: /home/z3r0d3v/projects/rea_ghidra (fork of morluto/rea @ 0ce0bcf0f; TypeScript MCP server/CLI + Java/Python bridges).
Goal: list EVERY place the codebase can make a REMOTE network call (anything not loopback / Unix socket),
with its destination, what triggers it, and whether it is on by default or opt-in. Also list loopback-only
connections separately (short table) so the user can see they are local.

## Rules

- Static, read-only. No network, no npm, no running code. Do not edit repo files. Write ONLY your report file.
- Cite file:line for every entry. Exclude pure comments, doc links, error-message URLs, schema/XML namespace
  URIs, and test fixtures' literal strings that are never fetched — but say in Coverage notes what you excluded.
- Look for: fetch/undici/http(s).request/get, WebSocket, net/tls connect, MCP StreamableHTTP/SSE clients,
  dns lookups, child processes that reach the network (npm/npx/bunx/pip/git clone|fetch|ls-remote/curl/wget/
  apt-get/brew/winget/docker pull/gh), browser automation that navigates to URLs, Python urllib/requests/
  socket, Java URL/HttpClient/Socket, shell scripts.
- For each remote call give: ID | file:line | mechanism | destination (literal host or "user-supplied URL" /
  "env/config var X, default Y") | trigger (command/tool name) | default-on? | gate/opt-out | notes.
- Telemetry/update checks/auto-downloads deserve special attention (default-on behaviour).

## Report format

# Egress <letter>: <scope>

## Summary (counts; any default-on remote calls)

## Remote calls (table)

## Loopback / local-only connections (table)

## Coverage notes

Reply in under 15 lines with counts, default-on calls, and the report path.
