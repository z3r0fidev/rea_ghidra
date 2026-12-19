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

### 2026-12-18 — upstream 2c0741f48 (4,353 commits) — SYNCED

<!-- sync:done upstream=2c0741f48 -->

- **Synced:** 2026-12-18 via merge commit `113a3d11a` (`git merge --no-ff upstream/main`, clean, no conflicts). Approved by the user. Pre-merge head `d2742af53` was tagged `pre-upstream-sync-2026-12-18` as a rollback point; the local tag was deleted after the sync was confirmed (never pushed). The `upstream` remote was missing from this clone and was re-added fetch-only (push URL `DISABLED`).
- **Range:** `0ce0bcf0f..2c0741f48` (2026-12-04 to 2026-12-19) · 4,353 commits (1,617 refactor, 1,097 fix, 832 test, 426 perf, 267 docs, 80 feat, 15 ci, 10 chore, 6 build) · 8,660 files changed (+654,338 / −294,005). Largest areas: `src/` (59%, `src/domain` 23%), `tests/` (27%), `scripts/` (8%).
- **Tags/releases:** `rea-agents-7.1.0` (package version 7.0.0 → 7.1.0).
- **Summary:** result-budget and paging work across many tools, offline inventories for more formats (Prefetch, PEF, Amiga Hunk, romfs, Cargo manifests, Python wheels, OpenAPI YAML), MCP discovery previews, browser `file:` capture and screenshot diffs, YARA-X support, a new Rizin real-provider workflow, and website fixes.
  - Ghidra-relevant (48 `(ghidra)`-scoped commits; 364 changed files with "ghidra" in the path): analyzer sub-options via `REA_GHIDRA_ANALYZER_OPTIONS` and a pre-analysis script; armhf lane verified and pinned (#1922); MIPS32 admission (shared libraries with an interpreter, recordless Release 1 soft-float, GNU FP ABI attributes); request interruption delivered while waiting for a bridge reply (#19775, #19471); structured startup-timeout diagnostics with JVM heap (#6142, #18427); thunk callers (#4891); universal Mach-O slice thinning (#6392); sibling dSYM staging (#10768); clean checkpoints kept after rejected edits (#20755); ARM ELF compatibility imports restored (#20632).
- **Breaking (14 `!` commits):** `feat(ghidra)!` #16940 (Ghidra's `__call0` prototype for call0 Xtensa ELF); `fix(ghidra)!` #16664 (Xtensa ELF refused unless `.xtensa.info` declares PC-relative literals); `fix(native)!` #15457 (`read_bytes` enforces the agent result budget; closes our report morluto/rea#15316); `fix(objc)!` #15176; `fix(cli)!` #19715 (decimal slice bounds in `--filter-output`); `feat(il2cpp)!` #14872, `feat(native)!` #14772, `feat(elf)!` #14863 (new per-call budgets); `fix(native)!` #15134; `fix(release-exposure)!` #15133; `fix(javascript)!` #15135; `fix(nuget)!` #19155; `fix(sqlite)!` (result budget); `fix(rizin)!` #10005.
- **Deps / CI / build:** Node pin `.nvmrc` 24.22.1 → 24.24.0 (npm 11.21.3 unchanged). `package.json`/`package-lock.json` changed: `cross-spawn` 7.1.2 → 8.0.0 (major), `isomorphic-git` 1.44.19 → 1.45.3, `@fast-check/vitest` 0.5.0 → 0.6.1, new `@babel/traverse` and `node-html-parser`, several patch bumps. About 50 workflow and action files changed, plus new `labeler.yml`, `scorecard.yml` and `real-rizin.yml`; no effect on the fork because Actions is disabled. Upstream also changed `AGENTS.md`, `SECURITY.md` (clarified provider bridge and MCP result limits) and `install.sh`. Run `npm ci` before local builds.
- **Upstream reports:** morluto/rea#15316 closed as completed (2026-12-11). #16161 still open: Cutter (#16259, #16240) and Hopper (#19333) fixes merged; the remaining Ghidra request-line limit is open PR #6991, and Ghidra worker admission is a separate remaining item. #16160 open; a contributor proposed `--http-token-file` on 2026-12-17. Both private advisories checked with `gh api repos/morluto/rea/security-advisories/<id>`: still in triage, unchanged since 2026-12-01.
- **Verification:** `npm ci` on Node 24.24.0 (via mise), then the 127 Ghidra test files (`git ls-files | grep -i ghidra | grep .test.`) through `npm run test:focused`, run offline under `bwrap --unshare-net`: 125 files passed, 2 skipped; 2,755 tests passed, 21 skipped, 0 failed (115 s). Previous run (2026-12-03): 114 files, 2,373 passed, 9 skipped. Skipped files: `ghidraBridgeHelpers.test.ts` (11) and `NativeAotProducer.test.ts` (1); the skip reason was not recorded. No real Ghidra installation was exercised.
- **Impact on fork:** low. The fork still differs from upstream only in `.fork/` (34 files). No `.claude/` or `.fork/` changes upstream.

### 2026-12-03 — upstream 0ce0bcf0f (360 commits) — SYNCED

<!-- sync:done upstream=0ce0bcf0f -->

- **Synced:** 2026-12-03 via merge commit `1843d38dc` (`git merge upstream/main`, clean, no conflicts). Approved by the user.
- **Range:** `8cacd2757..0ce0bcf0f` · 360 commits (183+ refactor, 136+ test, 12 feat, 15 fix/perf, 11 build/docs) · 647 files changed (+39,091 / −15,439).
- **Tags/releases:** none.
- **Summary:** mostly refactors that pull shared code into helpers and shared test fixtures. Features: firmware MMIO decoding on more architectures (ARM/Xtensa literal pools; RISC-V/MIPS32/PowerPC/ARM64 split immediates), CPU/endianness/load-base candidates for firmware blobs, vector tables (ARM A/R, AVR, 68000), privileged-instruction classification; MCUboot and MetaTrader EX4/EX5 inspection; FreeBSD non-turbo build; Mistral Vibe client registration; OpenAPI same-document path item refs; persisted `REA_WABT_BIN_DIRECTORY`.
- **Breaking:** `feat(firmware)!` `766c45de1`: `inspect_firmware_literal_pools` and `inspect_firmware_mmio_synthesis` are replaced by one tool, `inspect_firmware_mmio`.
- **Deps / CI / build:** `package.json`/`package-lock.json` changed (`cross-spawn` 7.0.6→7.1.2; `isomorphic-git`, `knip`, `lint-staged`, `oxfmt`, `oxlint`, `oxlint-tsgolint`, `tsrs` minor bumps; new `build:direct` scripts; patched `tar` in the private Skills verifier). Workflows: `actions/checkout` 4→7, `release-please-action` 4→5 (no effect; Actions disabled on the fork). Run `npm ci` before local builds.
- **Impact on fork:** low. No Ghidra code (`src/ghidra`, `bridge/ghidra`) and no `.fork/`/`.claude/` changes. `SECURITY.md`, `AGENTS.md`, `install.sh` unchanged.

### 2026-12-02 — upstream 8cacd2757 (556 commits) — SYNCED

<!-- sync:done upstream=8cacd2757 -->

- **Synced:** 2026-12-02 via merge commit `b85f31082` (`git merge upstream/main`, clean, no conflicts). Approved by the user.
- **Range:** `0e07a3c87..8cacd2757` · 556 commits · 1,668 files changed (+33,912 / −29,445).
- **Tags/releases:** none.
- **Summary:** mostly error-contract and result-budget work across tools, plus test consolidation. Largest areas: regenerated advertised schemas, `src/domain`, `src/application`, `src/artifacts`, `tests/boundary`.
  - Ghidra-relevant (8 commits): `read_bytes` limited to `MAX_READ_BYTES_LENGTH` on the TS side (#15583, our report morluto/rea#15316); bridge read-only rule computed once (#15442); refinement-only input rules served before the first call (#15437); test tightening.
  - HTTP MCP: a loopback bind now also admits declared hosts (#15439).
- **Breaking (12 `!` commits):** `fix(errors)!` #15372 and #15450 (producers declare retry class; `retry_class` is the only retry field of a target failure), #15581 (refusals reported by cause), `fix(native)!` #15583 (`read_bytes` length cap), `fix(artifacts)!` #15588 (reader limits reported as `resource_constraint`), `fix(call-graph)!` #15582, `fix(views)!` #15535, `feat(evtx)!` #15636 (paged event records), `fix(adb)!` #15620, `fix(pe)!` #15687, `fix(deb)!` #15432, `fix(resources)!` #15653 (Windows names ending in dot/space refused).
- **Deps / CI / build:** `package.json` and `package-lock.json` unchanged. 7 workflows changed (ci, nativeaot-fixtures, real-agentenv, real-android-metadata, real-client-registration, website-check, website-pages); no effect on the fork because Actions is disabled.
- **Impact on fork:** low. No `.fork/` or `.claude/` overlap. MCP clients that parse error `retry` fields or `read_bytes` with large `length` must adapt.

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
