# Fork maintenance (`.fork/`)

Fork-only files for `z3r0fidev/rea_ghidra`. Upstream (`morluto/rea`) never
touches this directory, so upstream merges stay conflict-free.

| File | Purpose |
|---|---|
| `upstream-check.sh` | Fetches `upstream/main` + `origin/main` and reports behind/ahead, incoming commits, diff summary, sensitive files, potential conflicts. `--hook` emits SessionStart JSON. |
| `UPSTREAM_SYNC_LOG.md` | Persistent log of pending and completed upstream syncs, with change summaries and impact. |
| `state/` | Last check result (gitignored). |

## Syncing manually

```bash
git fetch upstream
git checkout main
git merge upstream/main        # resolve conflicts if any
git push origin main
```
Or `gh repo sync z3r0fidev/rea_ghidra` (fast-forward only, no fork-only commits).
Then update `UPSTREAM_SYNC_LOG.md` (or let the `upstream-sync` agent do it next session).

## Fork policy (decided 2026-12-01, option A in `FORK_IDENTITY_PROPOSAL.md`)
- **This fork does not publish.** No npm packages, GitHub releases, website or docs deployments. `install.sh`, `package.json`, `server.json` and `mcp.json` intentionally keep upstream's identity. Install REA from upstream releases.
- **GitHub Actions is disabled** at the repo level (Settings → Actions), so upstream's release, deploy and self-hosted workflows can't run here. Re-enable only after deciding which workflows the fork should run.
- **Upstream-owned files are not edited for fork bookkeeping.** This keeps syncs conflict-free. Fork-only material lives in `.fork/`.
- **Security issues in upstream code** go to morluto/rea through private vulnerability reporting (see upstream `SECURITY.md`). Their details are never committed here, because this fork is public.
