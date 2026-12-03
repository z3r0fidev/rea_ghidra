<!-- Template: Design discussion · Area: MCP server / HTTP transport -->
# Optional authentication for the opt-in HTTP MCP transport (and session replacement)

## Context
`SECURITY.md` and `docs/reference/mcp-contracts.md` (Transports) state that HTTP MCP is plain HTTP with no client authentication, that the session ID is not an authentication boundary, and that the endpoint must stay in a trusted environment. This is a request to make that guidance enforceable. It is not a vulnerability report.

## Current behavior (source)
- `src/server/http/serveStreamableHttp.ts:623-632`: a non-loopback bind is admitted when `allowedHosts` is configured, and since #15439 a loopback bind also admits declared hosts. The Host/Origin allowlist defends against DNS rebinding from browsers, but any non-browser client can send an allowed `Host` header; it is not client authentication.
- `src/server/http/serveStreamableHttp.ts:390-401` (`#openInitialize`): a new `initialize` closes the live session ("session replaced"). On loopback, any local process, including one under another OS account, can therefore evict the active session and inherit the shared provider and active-target state.
- `serveEnvironment` reuses the same transport for the environment server.

## Proposal
1. Add an optional bearer token, `--http-token-file` / `REA_HTTP_TOKEN_FILE`, read from a 0600 file and compared in constant time. When the bind is not loopback, either **require** it, or require an explicit `--insecure-no-auth` acknowledgement.
2. When a token is configured, require it for `initialize`, so a session can't be replaced without it.
3. Mention in `doctor` output when the HTTP listener is unauthenticated.

## Alternatives
Keep the current behavior and document an authenticating reverse proxy recipe (for example Caddy or nginx with basic or mTLS auth) next to the non-loopback bind option.

**Source revision:** `8cacd2757`.
