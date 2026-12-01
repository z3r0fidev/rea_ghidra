# Upstream Sync Log

Fork: [`z3r0fidev/rea_ghidra`](https://github.com/z3r0fidev/rea_ghidra) (`origin`, branch `main`)
Upstream: [`morluto/rea`](https://github.com/morluto/rea) (`upstream`, branch `main`, fetch-only)

Maintained by the `upstream-sync` agent (`.claude/agents/upstream-sync.md`) and
checked at every Claude Code session start by `.fork/upstream-check.sh`.

Rules for this file:
- Every pending sync entry carries a marker `<!-- sync:pending upstream=<full-or-short-sha> -->`.
  The check script uses it to detect when that upstream commit has landed in `origin/main`.
- When a sync completes, move the entry to **Completed**, change the marker to
  `<!-- sync:done upstream=<sha> -->`, and record the merge commit and date.
- If upstream advances again while an entry is still pending, add a new pending
  entry for the new head (covering only the new range) rather than rewriting the old one.
- Newest entries first in each section.

## Pending

_None._

## Completed

### 2026-11-30 — Initial fork baseline
<!-- sync:done upstream=0b7f2229b52b -->
- **Upstream head:** `0b7f2229b` — test(cli): select export-web-scripts' capture file in the contract parity check (#15418)
- **Fork head:** `0b7f2229b` (identical; behind 0, ahead 0)
- **Setup:** cloned fork, added `upstream` remote (fetch limited to `main` + tags, push disabled).
- **Impact:** none — baseline.
