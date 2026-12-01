# Full Repo Review — Consolidated Summary (2026-11-30)

**Repo:** `z3r0fidev/rea_ghidra` @ `473d1ecbb` (fork of `morluto/rea` @ `0e07a3c87`)
**Method:** 12 specialist agents, static read-only review, risk-weighted sampling of ~10k files / ~1.56M TS lines. Orchestrator-planned (see `DISPATCH_PROMPTS.md`, `TRACKER.md`). Per-workstream reports: `01-…md` to `12-…md`.

## Verdict

**No Critical findings. One High, which applies only when the HTTP server is opted into a non-loopback bind.** For a project this size the security posture is strong:
- Processes are spawned without a shell.
- Archive parsers work in memory and enforce caps.
- Bridge sockets are loopback-only, use constant-time tokens and bound their frames.
- Credential redaction is structural.
- CI actions are SHA-pinned and the lockfile carries integrity hashes.
- Layering is clean and there are no import cycles.

Most of the risk sits in three areas:
1. Size limits are missing on some request paths.
2. Loopback services trust any local process.
3. The fork-specific gaps are its identity, Ghidra test coverage and the monolithic Java bridge.

| Severity | Count |
|---|---|
| Critical | 0 |
| High | 1 |
| Medium | 28 (27 after re-rating WS12-001 to Low) |
| Low | 71 |
| Info | 42 |
| **Total** | **142** |

| WS | Area | Agent | C | H | M | L | I |
|---|---|---|---|---|---|---|---|
| 01 | Ghidra provider & bridge | senior-code-reviewer | 0 | 0 | 4 | 7 | 5 |
| 02 | Process / exec / OS boundary | security-auditor | 0 | 0 | 1 | 6 | 4 |
| 03 | Archive / firmware / package formats | security-auditor | 0 | 0 | 1 | 4 | 4 |
| 04 | Native & managed binary analysis | senior-code-reviewer | 0 | 0 | 0 | 2 | 2 |
| 05 | Browser / capture / Electron / Frida | security-auditor | 0 | 0 | 3 | 3 | 4 |
| 06 | JavaScript & desktop analysis | senior-code-reviewer | 0 | 0 | 1 | 6 | 3 |
| 07 | MCP / CLI / config surface | security-auditor | 0 | 1 | 2 | 6 | 5 |
| 08 | Core domain / application architecture | system-architect | 0 | 0 | 3 | 9 | 2 |
| 09 | Other provider adapters | code-reviewer | 0 | 0 | 3 | 7 | 4 |
| 10 | CI/CD, supply chain, install | security-auditor | 0 | 0 | 2 | 8 | 4 |
| 11 | Test-suite health | staff-engineer | 0 | 0 | 6 | 6 | 2 |
| 12 | Scripts, docs, website | code-reviewer | 0 | 0 | 2 | 6 | 4 |

## Verified by the main session

These were checked against code (and one by running it) after the agents reported:

| ID | Result |
|---|---|
| WS07-001 | **Confirmed.** `serveStreamableHttp.ts:622-632`: a non-loopback bind needs only `allowedHosts`, and no authentication exists. Non-browser clients set the Host header freely. This only applies when an operator opts into a non-loopback bind. |
| WS01-001 | **Confirmed.** `ReaGhidraBridge.java:1074-1111` accepts `length` up to 2^53−1 and buffers into an unbounded `ByteArrayOutputStream`. The read is only limited by how much initialized memory the program has. |
| WS06-001 | Confirmed by measurement; security-sensitive; details withheld from this public fork and reported privately to upstream (SECURITY.md). |
| WS12-001 | **Confirmed, re-rated Medium → Low.** `rm -rf` on `REA_CONFORMANCE_BUILD`. The value is developer-controlled, so this is a footgun rather than an exploitable path. |
| WS12 note | **Refuted.** The docs say "27 read-only Ghidra operations" and that is correct: inventory has 17 − 2 naming = 15 and function has 14 − 2 mutating = 12. |

## Top issues (priority order)

### P1 — fix first
1. **Unbounded `read_bytes` across providers**: WS01-001 (Ghidra Java), WS09-001 (Hopper Python) and the WS07 Low (no contract maximum). This is one root cause. Add a maximum `length` in the shared contract (`src/contracts/…`) and enforce it again in each bridge. A large read can currently use up Ghidra's 2 GB heap, and `OutOfMemoryError` is not caught per request, so the session dies.
2. **HTTP MCP transport has no authentication**: WS07-001 (High, only on non-loopback). Either require a bearer token for any non-loopback bind or refuse such binds. Document that it must be loopback-only behind an authenticating proxy.
3. **WS06-001**: security-sensitive; details withheld from this public fork and reported privately to upstream (SECURITY.md).
4. **Loopback services trust every local process**:
   - WS07-002: a new `initialize` evicts the live MCP session.
   - WS09-002: the Cutter bridge accepts a full-size frame before authentication and has 8 slots that can be exhausted.
   - WS01 Low: the Ghidra accept loop is serial and can be starved.
   - WS09-008: the Hopper bridge parses JSON before checking the token.

   Authenticate first, bound the pre-auth frame tightly, and require a session token before replacing a session.
5. **WS07-003**: security-sensitive; details withheld from this public fork and reported privately to upstream (SECURITY.md).

### P2 — important
6. **Fail-open integrity checks**:
   - WS03-001: apktool builds with known path-escape CVEs still run on untrusted APKs.
   - WS03-005: a JADX jar whose hash doesn't match the pin is still launched.

   Both should refuse by default and allow an explicit override.
7. **Credential digests**: WS05-001. Cookie and storage values are published as unsalted SHA-256, which contradicts `CaptureRedaction`. Use a keyed or salted per-capture HMAC, or drop the digests.
8. **Frida script exfiltration path**: WS05-003. The script file is read with no size cap or path restriction and can be sent to a remote device without TLS.
9. **Orphaned child processes**:
   - WS02-001: POSIX providers are spawned detached and have no SIGHUP or parent-death handling.
   - WS12-002: 63 verifiers use raw `execFile` timeouts, and the real-Ghidra verifier can leave a JVM running.
   - WS02-004: some calls have unbounded `maxBuffer` and no timeout.
10. **Ambient environment passed to tools that handle hostile input**: WS03-002 (unblob and binwalk), WS05 Low (tshark, mitmdump, the SQLite worker, `LD_LIBRARY_PATH` to Chromium), WS02 Info. Use allowlisted environments wherever untrusted input is processed.
11. **Self-hosted runner workflows without gates**: WS10-001 (`real-hopper`, `real-hopper-linux`, `real-cutter`). Add a `github.ref == 'refs/heads/main'` guard and an `environment:` approval, as `real-ghidra-windows` already has.

### P3 — quality and maintainability
12. **Test-suite trust gaps** (WS11):
    - Ghidra NativeAOT and bridge-helper tests skip silently in CI (WS11-001, WS11-004).
    - Windows-gated tests come from a hand-kept list (WS11-003).
    - Hostile-input cases use a bare `.rejects.toThrow()` (WS11-005).
    - There are unscaled wall-clock bounds (WS11-006).
    - Mutation testing gates nothing (WS11-002).

    Add skipped-test accounting to CI.
13. **Architecture drift** (WS08): Ghidra and Hopper policy literals sit in the shared session layer (WS08-001). There is a duplicated paging loop (WS08-002) and 23 `as unknown as JsonValue` escapes (WS08-003).
14. **The `ReaGhidraBridge.java` monolith** (WS01-002): 9,072 lines with 101 touches in 60 days. The "no mutation authority" rule is re-derived in about 8 places (WS01-003).

## Fork-specific notes (rea_ghidra)

**Fork identity (WS10-002 and WS10-003, fix in the fork):**
- `install.sh`, `package.json`, `server.json`, `mcp.json`, CODEOWNERS and SECURITY.md all still point at `morluto/rea`.
- GitHub Actions is enabled on the fork, but no workflows have run.
- **Keep workflows off** until `release.yml`, Pages and Cloudflare are disabled or re-targeted. Otherwise they could try to publish under upstream's names.
- WS10-004: CodeQL is off unless `vars.REA_CODEQL_ADVANCED` is set. Enable default setup on the fork.

**Ghidra focus, the gaps that matter most:**
- WS01-001: the bounded `read_bytes` fix.
- WS01-003: unify the mutation-authority predicate.
- WS01-004 and WS11-004: real Java-side tests for authentication and framing.
- WS11-001: wire `GSON_JAR` into CI.
- WS11-005: tighten the checkpoint traversal assertions.
- WS12-002: the real-Ghidra verifier can leak JVMs.
- About 70% of `ReaGhidraBridge.java` was not reviewed. This covers the decompiler, switch recovery, the C-declaration parser and type edits. **Recommended follow-up: a dedicated deep review of the bridge interior.**

**Upstream-sync strategy:**
- Almost every finding is in upstream-owned code. Fix it **upstream**, by opening issues or PRs at morluto/rea, rather than patching the fork.
- Fork-side patches to fast-churning files (`ReaGhidraBridge.java`, `BinarySession.ts`) will conflict on nearly every sync, because upstream lands about 25 commits a day.
- Keep fork-only changes confined to `.fork/`, fork identity files and CI enablement.

## Coverage and blind spots

- **Static only.** There was no execution, no tests, no `npm audit` and no knip, because `node_modules` is absent. Dependency CVEs were assessed only from the lockfile.
- **Sampled.** Deep reads ranged from about 5% (WS04: 25 of 557 files) to most of the boundary files in the P0 areas. Each report's *Coverage notes* lists what it did not reach.
- **Not reviewed or only shallowly reviewed:**
  - the interior of `ReaGhidraBridge.java` (about 70%)
  - `bridge/nativeaot`
  - DWARF, ELF unwind, .NET metadata, pyc, BEAM and NTFS parsers
  - UBI, VBMeta, ISO9660, EVTX and UEFI parsers
  - `SafeOutputTree`
  - ASAR and SAZ extraction
  - most CLI command modules
  - about 300 `analysisView` files
  - submodule contents (only the pointers were checked)
  - GitHub repo settings (branch protection, environments, runner groups)
- **Lower-confidence items** are flagged in the reports: WS05-002 (mitmproxy field names), WS09-003 (Hopper object identity), WS02-002 (Windows search order) and the Java API usage in WS01.

## Suggested follow-ups

1. Deep review of the `ReaGhidraBridge.java` interior. This is the fork's focus and had the lowest coverage.
2. Parser fuzz or deep review for the unreached binary parsers (WS03 and WS04 lists).
3. Once dependencies are installed: run `npm audit`, knip, the full test suite and Stryker against the Ghidra modules.
4. Fork hygiene PR: re-identify the fork and gate or disable the release workflows.
5. File upstream issues for P1 items 1–5.

## Addendum: WS13 Ghidra bridge deep review (2026-12-01)

This follow-up covers the roughly 70% of `bridge/ghidra/ReaGhidraBridge.java` that WS01 did not read, plus `ReaGhidraRiscvCallingConvention`, `MipsSoftFloat`, `PrepareDol`, `PrepareCom` and `bridge/nativeaot`. Every line in the assigned ranges was read. Brief: `13-DEEP_REVIEW_BRIEF.md`.

| WS | Lines / files | Agent | C | H | M | L | I |
|---|---|---|---|---|---|---|---|
| 13A | 2232-4185: C declarations, type and signature edits, naming mutation | security-auditor | 0 | 0 | 1 | 6 | 2 |
| 13B | 900-2165 and 4180-5310: memory, relocations, assembly, references, inventory | senior-code-reviewer | 0 | 0 | 4 | 6 | 2 |
| 13C | 5310-7140: switch recovery, decompile-ahead, function boundaries, no-return | senior-code-reviewer | 0 | 0 | 5 | 10 | 1 |
| 13D | 7130-9010 plus the smaller Java bridges | senior-code-reviewer | 0 | 0 | 3 | 11 | 4 |
| **Total** | | | **0** | **0** | **13** | **33** | **9** |

**Invariants confirmed by WS13:**
- Caller C text can write types only under `/rea_caller_defined`.
- All four mutation paths roll back on failure and are gated for read-only and Windows P0.
- No loader preparer or calling-convention code writes program bytes.
- Graph traversals terminate.
- The decompiler lifecycle is sound.
- The C tokenizer has no ReDoS.

**Main themes:**
1. **Unbounded result building in the bridge.** References, assembly, callers, xrefs, relocations (WS13B-001, WS13D-002) and function-boundary limitations (WS13C-007) are fully materialized before the TS reply cap applies. This is the same root cause as WS01-001, so a per-request output budget inside the bridge would fix all of them.
2. **Memory retention.** Name, procedure and string inventories are never evicted (WS13B-002). Strings are copied once per reference (WS13D-001). Up to 64 read-ahead results are held strongly, plus up to 8 extra decompiler processes (WS13C-003). The Swift literal budget is derived from free heap (WS13D-003).
3. **Lost partial facts on one exception.** One failing AArch64 relative-table recovery (WS13C-001), relocation read (WS13B-004) or rename (WS13A-001, the Java twin of WS09-004) fails the whole request and discards facts already computed.
4. **Concurrency and cancellation.** Streaming writers can't be cancelled (WS13B-003). Decompile-ahead disposal waits only 10 s (WS13C-004).
5. **Overstated certainty.** Some AArch64 mappings are labelled "high" without checking for relocation or writability (WS13C-002), and call coverage reports `complete` while callers are unknown.

None of these is security-sensitive under upstream's SECURITY.md. They are ordinary bug and hardening reports and suitable for public upstream issues.
