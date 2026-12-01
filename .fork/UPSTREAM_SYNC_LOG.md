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

### 2026-11-30 — upstream 0e07a3c87 (4 commits) — SYNCED
<!-- sync:done upstream=9258370c14e8 -->
<!-- sync:done upstream=0e07a3c876c8 -->
- **Synced:** 2026-11-30 via merge commit `c46ca5265` (`git merge upstream/main`, clean, no conflicts)
- **Range:** `0b7f2229b..0e07a3c87` · 4 commits. The pending entry for `9258370c1` was logged first; upstream then advanced 2 more commits before the merge.
- **Tags/releases:** none
- **Summary:**
  - Hopper (#15354): `HopperRequestQueue` now tracks one request stage (queued/sent/replied) and one caller state (waiting/settled/cancelled/timed_out). Cancelling after Hopper received the request reports cleanup `pending`, outcome `unknown`.
  - Delivery (#15396): over-budget results and errors are delivered inside the agent result budget. Oversized failures become a bounded summary with `details.omitted_details` and `details.failure_delivery`.
  - Session (#15356): the open-target prerequisite is declared, admitted and advertised through one owner.
  - Tests (#15419): the wasm refusal test asserts structured facts instead of the reason sentence.
- **Breaking:**
  - `fix(hopper)!`: `binary_session` `analysis_activity.providers[].active.caller_state` can now be `timed_out` (previously `cancelled`).
  - `fix(delivery)!`: summary-only results put `{"summary", "delivery"}` in `structuredContent`. The second `{"delivery"}` text block and `_meta["rea/agent-budget-delivery"]` are removed. Oversized MCP errors and one-shot CLI failures are now summarized unless `detail: "complete"` is passed.
- **Deps / CI / build:** none. Advertised schemas under `scripts/verify/advertised-schemas/` were regenerated.
- **Impact on fork:** low for the fork itself (no Ghidra code, no deps, no `npm ci`). MCP clients that read `structuredContent` or `_meta` of budgeted results must adapt.

### 2026-11-30 — Initial fork baseline
<!-- sync:done upstream=0b7f2229b52b -->
- **Upstream head:** `0b7f2229b` — test(cli): select export-web-scripts' capture file in the contract parity check (#15418)
- **Fork head:** `0b7f2229b` (identical; behind 0, ahead 0)
- **Setup:** cloned fork, added `upstream` remote (fetch limited to `main` + tags, push disabled).
- **Impact:** none — baseline.
