# Fork Task List

Status legend: `[ ]` not started · `[~]` in progress · `[x]` done · `[!]` blocked / needs decision

## Post-review follow-ups (from `.fork/reviews/2026-11-30-full-review/SUMMARY.md`)

- [x] **T1. Commit and push the review to the fork.** Commit `.fork/reviews/2026-11-30-full-review/` and this task list to `origin/main`.
- [x] **T2. Deep review of the rest of `bridge/ghidra/ReaGhidraBridge.java`.** About 70% of the 9,072 lines were not covered in WS01. Split it across specialist agents by line range. Output goes to `.fork/reviews/2026-11-30-full-review/13-ghidra-bridge-deep-*.md`.
- [x] **T3. Draft upstream issues for the top 5 fixes.** Drafts only, in `.fork/upstream-issues/`. Filing on morluto/rea needs explicit approval.
- [x] **T4. Prepare fork identity changes and keep release workflows off.** Write a proposal plus a list of workflows to disable. Applying it (file edits or repo settings) needs a decision and approval.

## Log

- 2026-11-30: Task list created.
- 2026-12-01: T1 done (0a552c1cd pushed). T2 started.
- 2026-12-01: T2 dispatched (WS13A–D, 4 agents). T3 started.
- 2026-12-01: T3 done: 5 drafts in .fork/upstream-issues/ (3 public, 2 private per SECURITY.md). Nothing filed. T4 started.
- 2026-12-01: T4 proposal written (.fork/FORK_IDENTITY_PROPOSAL.md). Waiting on a decision: option A, B or C.
- 2026-12-01: ISSUE: the fork is PUBLIC, and the T1 push (0a552c1cd) exposed details of 2 findings that upstream's SECURITY.md routes to private reporting (WS06-001, WS07-003). Private drafts are now gitignored. Remediation waiting on a decision.
- 2026-12-01: Disclosure fixed. Redaction pushed (74682156a). Both private reports submitted to morluto/rea: GHSA-5j88-f3vf-23hr and GHSA-75rc-333j-6mqq (state: triage).
- 2026-12-01: T2 done. WS13A-D cover the rest of ReaGhidraBridge.java plus the small Java bridges: 0C/0H/13M/33L/9I. Addendum is in SUMMARY.md.
- 2026-12-01: T4 done with option A. GitHub Actions is disabled on the fork and the fork policy is in .fork/README.md. No upstream files were edited.
- 2026-12-02: Public drafts refreshed against upstream 8cacd2757 and posted with approval: #1 as a comment on morluto/rea#15316 (TS-side fix already merged in #15583), #2 as morluto/rea#16160, #5 as morluto/rea#16161.
- Open: watch #15316, #16160, #16161 and the two private advisories for maintainer responses.
- 2026-12-03: Synced upstream to 0ce0bcf0f (1843d38dc). npm ci on Node 24.22.1. Network egress inventory (2 security-auditor agents) in .fork/reviews/2026-12-03-network-egress/: Ghidra lane is loopback-only; default-on remote calls are the npm update check, Linux Hopper launcher verification and Turborepo telemetry. Ghidra vitest suites passed offline (bwrap --unshare-net): 114 files, 2,373 passed, 9 skipped.
- 2026-12-18: Synced upstream to 2c0741f48 (113a3d11a; rea-agents 7.1.0, 4,353 commits, clean merge). Re-added the fetch-only `upstream` remote. npm ci on Node 24.24.0. Ghidra tests passed offline (bwrap --unshare-net): 127 files (125 passed, 2 skipped), 2,755 passed, 21 skipped. Upstream reports: #15316 closed as fixed (#15457); #16161 open, only the Ghidra part left (PR #6991 plus worker admission); #16160 open with a volunteer. Pushed to the fork (origin/main d2742af53..1aa07e3d7).
- 2026-12-19: Found why two Ghidra test files were skipped: the machine had no Java or Ghidra. After installing Ghidra 12.2 and OpenJDK 25, `ghidraBridgeHelpers.test.ts` passes (11/11). `NativeAotProducer.test.ts` still skips unless `JAVA_HOME` and `GSON_JAR` are set, and with them set it fails: upstream commit 824a994ad7 (#13548) made `bridge/nativeaot/NativeAotExtension.java` import `nativeaot.objectmodel.MethodTable`, but `tests/fixtures/nativeaot-producer/stubs/` has no MethodTable stub, so javac cannot find the symbol. No upstream workflow sets `GSON_JAR`, so CI always skips it. Later the same day, with the maintainer's approval, the issue was drafted (`.fork/upstream-issues/06-bug-nativeaot-producer-stub-drift.md`, `070071cafe`) and filed as morluto/rea#21593 (recorded in `2a706a59ff`). OPEN upstream: watch #21593. The other partial skips are Windows-only or macOS-only tests, expected on Linux.
- 2026-12-19: Decision: the maintainer now builds REA from this fork for local daily use (`npm run build:cached`, registered with Claude Code at user scope, so no `.mcp.json` in the repo). Rebuild after each upstream sync; re-register if `.nvmrc` changes. No repo files changed. Providers set up locally: Ghidra 12.2 with OpenJDK 25, Hopper 6.7.0 (demo), JADX headless MCP 0.8.0 (configured, not tested on an APK), Kuna 1.1000, IDA Free 9.3 with the ida-free-mcp plugin v1.1.4. All but JADX decompiled the same test function through REA. Caveat: plugin v1.1.4 listens on all interfaces and ignores `IDA_MCP_HOST`; the fix (upstream 4622f15c) is not in a release yet, so keep the host firewall closed for the plugin port until it is.
- 2026-12-19: Follow-up: JADX headless MCP 0.8.0 was tested through the local REA build on a small sample APK (a tutorial Android app, nothing downloaded). Class search found 191 classes, 4 of them the app's own; class inspection of the main activity found 4 methods and one field; method inspection of `sendMessage` returned complete Java source with no fallback, about 3 s per call. All five providers (Ghidra, Kuna, Hopper, IDA Free, JADX) have now passed a real test. No repo files changed.
