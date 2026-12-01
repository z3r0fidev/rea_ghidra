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
