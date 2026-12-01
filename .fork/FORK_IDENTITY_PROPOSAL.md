# T4: Fork identity and workflow proposal

Source: review findings WS10-002, WS10-003 and WS10-004 (`.fork/reviews/2026-11-30-full-review/10-cicd-supply-chain-install.md`).

## Current state (checked 2026-12-01)
- `z3r0fidev/rea_ghidra` is **public**. Actions is enabled at the repo level, but no workflow has ever run: GitHub holds fork workflows until they are turned on in the Actions tab.
- The fork still identifies as upstream:
  - `package.json` (name `rea`, repository `morluto/rea`), `server.json`, `mcp.json`.
  - `install.sh` resolves `api.github.com/repos/morluto/rea/releases/latest` and installs upstream `rea-agents`.
  - `.github/CODEOWNERS` and `SECURITY.md` name upstream maintainers.
- How often upstream changed each identity file in the last 30 days:

| File | Commits |
|---|---|
| `package.json` | **82** (release-please bumps it on every release) |
| `mcp.json` | 5 |
| `server.json` | 4 |
| `install.sh` | 2 |
| `SECURITY.md` | 2 |
| `CODEOWNERS` | 0 |

## Workflows that must never run on the fork as-is

| Workflow | Why |
|---|---|
| `release.yml` | release-please, npm publish (OIDC) and GitHub releases. It would try to publish package `rea`. |
| `release-recovery.yml`, `release-abandon.yml` | Release lifecycle. |
| `website-pages.yml`, `pages.yml` | Deploy the website and docs (Cloudflare / Pages). |
| `real-hopper.yml`, `real-hopper-linux.yml`, `real-cutter.yml`, `real-ghidra-windows.yml` | Need self-hosted runners the fork doesn't have. They would queue forever. |
| `cache-retention.yml`, `ci-timings.yml`, `mutation.yml` | Scheduled upstream housekeeping that only burns minutes. |

The rest (`ci.yml`, `codeql.yml`, `ci-full-pr.yml`, `pr-title.yml` and the `real-*` workflow_call lanes) are safe. They would cost a lot of Actions minutes, because the full CI is very large.

## Options

### A: Settings-only, no file changes (recommended)
- Leave every upstream-owned file untouched, so syncs stay conflict-free.
- Keep the fork's workflows off. Either keep Actions disabled entirely (`gh api -X PUT repos/z3r0fidev/rea_ghidra/actions/permissions -F enabled=false`), or enable Actions and run `gh workflow disable` on every workflow in the table above.
- State in `.fork/README.md` that this fork does not publish and that installs come from upstream releases.
- Turn on CodeQL default setup in the repo settings if you want code scanning (WS10-004).
- **Trade-off:** `install.sh` and `package.json` still say upstream. That's correct as long as the fork doesn't publish its own builds.

### B: Full re-identification
- Rename the package (for example `@z3r0fidev/rea-ghidra`), retarget `repository`/`homepage`/`bugs`, `server.json`, `mcp.json` and `install.sh`, rewrite CODEOWNERS and SECURITY.md, and edit `release.yml` and the website workflows to target the fork.
- **Trade-off:** `package.json` alone would conflict on almost every upstream sync (82 upstream commits in 30 days), and the release workflow changes need ongoing upkeep. This only makes sense if the fork will ship its own npm releases.

### C: Middle ground
- Option A, plus edit only the rarely-changing files: `.github/CODEOWNERS` (0 changes in 30 days) and a fork note at the top of `SECURITY.md` (2 changes), so fork-specific reports reach you.
- **Trade-off:** occasional, small conflicts.

## Recommendation
Choose **A**, or **C** if you want fork-specific security contacts. Revisit B only if you decide to publish fork builds.
