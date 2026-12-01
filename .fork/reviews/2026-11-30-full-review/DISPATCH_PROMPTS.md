# Dispatch prompts (full review 2026-11-30)

Pass each section below verbatim (everything under its heading) as the prompt of the named agent type. Reports go to the paths stated in each prompt.

Path precedence: where scopes overlap, the dedicated (lower-numbered, narrower) workstream owns the file. Reviewers should skip overlapping files they are told another workstream owns.

## WS01-ghidra-provider-bridge

Agent type: senior-code-reviewer | Priority: P0 | Approx files: 297

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS01 ghidra-provider-bridge review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS01-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS01 ghidra-provider-bridge - Ghidra provider and Java bridge (fork focus)
Priority: P0. Approximate tracked files in scope: 297.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- src/ghidra/**
- bridge/ghidra/** (Java)
- bridge/nativeaot/** (Java)
- third_party/ghidra-nativeaot (submodule pointer only)
- scripts/build-ghidra-nativeaot.mjs
- scripts/create-ghidra-windows-fixture.mjs
- scripts/generate-nativeaot-fixtures.mjs
- scripts/verify-real-ghidra-windows.mjs
- scripts/**/*ghidra*
- src/config/*ghidra* and Ghidra-related settings in src/config
- docs/providers/** (Ghidra pages)
- .github/workflows/{ghidra-bridge-sources,nativeaot-fixtures,real-ghidra-windows}.yml
- tests/**/*ghidra* and tests/**/*nativeaot* (read for coverage assessment, not line-by-line)

FOCUS CHECKLIST:
1. Bridge transport: src/ghidra/GhidraTransport.ts, GhidraSocketConnection.ts, protocol.ts. Check socket binding (loopback only?), auth/token on the socket, framing, max message size, timeouts, partial reads, backpressure, malformed-frame handling, and cleanup on disconnect.
2. Java bridge (bridge/ghidra/ReaGhidra*.java): untrusted input handling, command dispatch, resource lifetime (Program/Project/transactions closed), exception leakage, unbounded output (decompile or listing size), thread safety, and any path where a bridge call can mutate the program or executable bytes. AGENTS.md states Ghidra uses ephemeral databases, does not modify executable bytes and drives no GUI, and that Windows Ghidra P0 has no mutation authority. Verify this invariant in code.
3. Project and temp directory handling (GhidraTemporaryDirectory.ts): permissions, race and symlink safety, cleanup on crash, and collisions.
4. Process launch of Ghidra (analyzeHeadless or equivalent): argv construction, shell use, env passthrough, install-dir discovery (bring-your-own Ghidra, never install), version checks, and JVM options.
5. Loaders and preparers (ReaGhidraPrepareElfLoad/Dol/Com/Raw, GhidraVerifiedLoadImageFormats.ts, ReaGhidraApplySeeds, NoReturnFix, MipsSoftFloat, RiscvCallingConvention, AnalysisOptions): correctness, bounds on untrusted binary-derived values, integer overflow in address math, and error handling.
6. TS/Java contract drift: do protocol.ts and the Java side agree on message shapes, error codes and versions? Check the ghidra-bridge-sources workflow for how drift is detected.
7. Windows P0 and native AOT path (nativeaot bridge, build script, fixtures): supply chain of the submodule and fixture generation, hash pinning, download behaviour.
8. Error algebra and Result usage per AGENTS.md; evidence provenance preserved; partial facts kept.
9. Test adequacy for this area: which behaviours have boundary or conformance tests and which do not.

SAMPLING STRATEGY:
Read in full: GhidraTransport.ts, GhidraSocketConnection.ts, protocol.ts, GhidraTemporaryDirectory.ts, bridge/ghidra/ReaGhidraBridge.java, ReaGhidraBundleActivator.java, ReaGhidraExtensions.java. Then list src/ghidra with `git ls-files src/ghidra`, read every non-test file over ~150 lines and skim the rest. Read the other Java files fully (each is small). For tests, only list and grep for coverage of the risky behaviours above. Run `git log --since=60.days --name-only -- src/ghidra bridge/ghidra scripts` and prioritise recently churned files. Risky-pattern greps: spawn/execFile, net.createServer/listen/connect, writeFileSync/mkdtemp/rm, JSON.parse, Runtime.exec/ProcessBuilder in Java, Program transaction start/end.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/01-ghidra-provider-bridge.md using the report format above, then reply with the brief summary.
```

## WS02-process-exec-os-boundary

Agent type: security-auditor | Priority: P0 | Approx files: 311

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS02 process-exec-os-boundary review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS02-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS02 process-exec-os-boundary - Process spawning, OS boundary and native helpers
Priority: P0. Approximate tracked files in scope: 311.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- src/process/**
- src/main/**, src/main.ts
- src/platform/**, src/signals/**, src/windows/**
- src/domain/process/**, src/application/process/**
- src/gdb/**, src/rizin/**, src/objdump/**
- native/windows/** (C++ addon: ACLs, handles, process)
- bridge/process/** (Swift), bridge/native/** (Swift and lldb tracer)
- bridge/pwndbg/**, bridge/pwntools/**, bridge/agentenv/** (Python)
- third_party/pwndbg, third_party/pwntools (README and pointers only)
- scripts/rea-android-workspace-guardian.mjs, scripts/run-exclusive*.mjs (as they relate to process ownership)

FOCUS CHECKLIST:
1. Every spawn/exec/execFile/fork site: argv versus shell string, injection via caller-supplied values, option injection (leading '-'), env allowlist or passthrough, cwd, stdio handling, detached processes.
2. Process-ownership and lifecycle: kill-on-timeout, process-tree termination, orphan prevention, zombie handling, signal propagation, PID reuse races, run-token files.
3. Output and time bounds: max stdout/stderr capture, timeouts, deadline propagation, memory growth.
4. native/windows C++: private DACLs, handle closing, TOCTOU, buffer sizes, integer width, error-path leaks, unsafe string functions. This is C/C++ and Swift code.
5. Python bridges: pickle/eval/exec, subprocess shell=True, unvalidated paths, sandbox escape from debugger scripting (pwndbg, pwntools, lldb tracer).
6. Privilege handling: sudo/elevation, setuid, chmod and umask, Windows token and authority.
7. Fail-closed behaviour when a tool is missing or a version is unsupported (see CONTRIBUTING fail-closed rule).

SAMPLING STRATEGY:
Start with `git grep -nE "child_process|spawn\(|execFile|exec\(|fork\(" -- src/process src/gdb src/rizin src/objdump src/main src/platform src/windows` and enumerate every call site into a table in your notes. Read src/process fully for the supervisor/owner modules (largest non-test files first, `git ls-files src/process | xargs wc -l | sort -rn | head -30`). Read all of native/windows/src/*.cc/*.hpp (9 files). Read each bridge Python/Swift file fully. Skim test files only to confirm coverage. Check churn via `git log --since=60.days --name-only` on these paths.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/02-process-exec-os-boundary.md using the report format above, then reply with the brief summary.
```

## WS03-archive-firmware-package-formats

Agent type: security-auditor | Priority: P0 | Approx files: 326

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS03 archive-firmware-package-formats review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS03-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS03 archive-firmware-package-formats - Archive extraction, firmware, package and mobile formats
Priority: P0. Approximate tracked files in scope: 326.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- src/filesystem/**, src/compression/**
- src/domain/{zip,iso9660,evtxArchive,compression,firmware,android,apkSignature}/**
- src/firmware/**, src/uefi/**, src/deb/**, src/vsix/**, src/nuget/**, src/oci/**
- src/apkSignature/**, src/apktool/**, src/adb/**, src/android/**
- src/application/decompileDirectory/**, src/application/artifacts/**
- bridge/android/** (ReaJadxBridge.java)
- third_party/binwalk, third_party/unblob (pointers only)

FOCUS CHECKLIST:
1. Zip-slip and tar/OCI layer path traversal: entry-name normalisation, absolute paths, '..', drive letters, symlink and hardlink entries, device files, case-folding collisions, NUL bytes, Unicode normalisation.
2. Decompression bombs: ratio and total-size limits, nested archives depth, entry-count limits, streaming versus buffering, memory budgets.
3. Symlink handling and realpath checks on output directories, TOCTOU between check and write, permissions and chmod on extracted files (setuid bits).
4. Header parsing of untrusted data: integer overflow, offset/length bounds, loops that do not terminate on cyclic structures, recursion depth (ISO9660, UEFI, EVTX, APK signing block, deb ar, OCI manifests).
5. adb and apktool and JADX integration: command construction, device selection, pushing/pulling paths, shell strings sent to device, output limits.
6. Signature verification logic (apkSignature): correct algorithm, no fail-open, digest comparison, certificate handling.
7. Network pulls in oci/nuget/vsix (registries): URL validation, redirects, digest verification, TLS, size caps.
8. Cleanup of partial extractions and temp directories.

SAMPLING STRATEGY:
Run `git grep -nE "unzip|inflate|gunzip|zlib|tar\b|extract|symlink|realpath|readlink|mkdtemp|createWriteStream" -- <scope>` and review every hit's enclosing function. Read the largest non-test files per directory first (`git ls-files <dir> | grep -v test | xargs wc -l | sort -rn | head`). Read src/filesystem and src/compression fully. For each format parser, read the entry-point reader and the bounds-check helpers. Test files: check only whether hostile-input (bomb, traversal, truncated) cases exist.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/03-archive-firmware-package-formats.md using the report format above, then reply with the brief summary.
```

## WS04-native-managed-binary-analysis

Agent type: senior-code-reviewer | Priority: P1 | Approx files: 876

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS04 native-managed-binary-analysis review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS04-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS04 native-managed-binary-analysis - Native, managed and other binary-format analysis
Priority: P1. Approximate tracked files in scope: 876.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- src/native/**, src/domain/native/**, src/application/native/**
- src/domain/{pe,apple,linux,windows,formatMetadata,managed,il2cpp,pcap,rust,python,evm,gpu,signals}/**
- src/application/{managed,binary,binaryDiagnostics,wasm}/**
- src/il2cpp, src/dotnet, src/wasm, src/evm, src/kernel, src/pcap, src/rust, src/go, src/python, src/erlang, src/labview, src/v8, src/flutter, src/gpu, src/yara
- third_party/wabt, third_party/evmole (pointers only)

FOCUS CHECKLIST:
1. Parsers of untrusted binaries (PE, ELF, Mach-O, .NET metadata, IL2CPP, WASM, pcap, EVM bytecode, Hermes/V8, Flutter snapshots, LabVIEW, BEAM): bounds checks, offset and size arithmetic, integer overflow and truncation, unbounded loops or recursion, allocation sized from file data, missing max-size budgets.
2. Budget and DoS: caps on entries, strings, symbols, relocation counts, decompression, and time; pagination and result-size limits per the limits-and-recovery doc.
3. Correctness of identity and evidence: offsets, RVAs versus file offsets, endianness, 32/64-bit assumptions, signed versus unsigned handling.
4. Tagged error algebra and Result usage; unknown versus absent handling per AGENTS.md; partial facts preserved.
5. Layering: domain code importing provider or engine code (violating inward dependency flow).
6. External tool invocation in this scope (wabt, yara, evmole, kernel tooling): argv safety, path handling.
7. Dead code, duplicated decisions, brittle regexes on binary-derived text.

SAMPLING STRATEGY:
This scope is large: do not read everything. Rank files by size (`git ls-files <dirs> | grep -v '\.test\.' | xargs wc -l | sort -rn | head -60`) and by 60-day churn, then deep-read about 30 parsers' entry points and bounds helpers. Use greps for `Buffer.alloc|new Uint8Array\(|readUInt|readBigUInt|slice\(|subarray|while \(true\)|for \(;;\)|JSON.parse|new RegExp` across scope and examine hits where the operand is derived from file bytes. Record explicitly which formats you did not reach.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/04-native-managed-binary-analysis.md using the report format above, then reply with the brief summary.
```

## WS05-browser-network-capture-electron

Agent type: security-auditor | Priority: P0 | Approx files: 264

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS05 browser-network-capture-electron review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS05-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS05 browser-network-capture-electron - Browser automation, network capture, Electron, Frida and credential redaction
Priority: P0. Approximate tracked files in scope: 264.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- src/browser/**, src/captures/**, src/inspector/**, src/electron/**, src/frida/**, src/sqlite/**
- bridge/mitmproxy/** (Python)
- third_party/web-network-captures (pointers)
- scripts/electron-active-hook.cjs, scripts/electron-active-hook-boundaries.cjs

FOCUS CHECKLIST:
1. Credential and secret redaction: Authorization/Cookie/Set-Cookie/token query params, HAR and mitmproxy capture output, logs, error messages, evidence artifacts. AGENTS.md says transport authentication credentials and explicitly marked sensitive values are redacted but secrecy is not inferred from names; check both directions.
2. Browser/CDP/DevTools endpoints: binding to loopback only, remote-debugging port exposure, auth, origin checks, WebSocket handling, SSRF via caller-supplied URLs, file:// handling, download directories.
3. Electron active hook and Frida injection: what code is injected, from where, integrity, scope limits, cleanup and detach; arbitrary-JS evaluation boundaries.
4. mitmproxy capture addon: certificate and CA handling, proxy bind address, data-at-rest permissions.
5. SQLite use (src/sqlite): parameterised queries, file permissions, WAL and temp files, untrusted database files opened read-only, size limits.
6. Capture storage: path construction from URLs or hostnames (traversal), file permissions, retention, size caps.
7. Timeouts, resource cleanup of browser processes and sockets.

SAMPLING STRATEGY:
Grep `git grep -nE "redact|Authorization|Cookie|password|token|secret|bearer" -- src/browser src/captures src/inspector src/electron src/frida bridge/mitmproxy` and trace each redaction path end-to-end, then look for output paths that bypass it. Read the CDP/inspector connection setup and listen/bind calls fully. Read the sqlite module (9 files) and the Frida module (6 files) fully. For src/browser (217 files) read the 15 largest non-test files and every file matching spawn/launch/connect.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/05-browser-network-capture-electron.md using the report format above, then reply with the brief summary.
```

## WS06-javascript-desktop-analysis

Agent type: senior-code-reviewer | Priority: P1 | Approx files: 844

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS06 javascript-desktop-analysis review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS06-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS06 javascript-desktop-analysis - JavaScript recovery and desktop-app analysis
Priority: P1. Approximate tracked files in scope: 844.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- src/javascript/**, src/domain/javascript/**, src/application/javascript/**
- src/desktop/**, src/domain/desktop/**, src/application/desktop/**
- third_party/wakaru (pointer)

FOCUS CHECKLIST:
1. Handling of untrusted JavaScript: any eval, new Function, vm module, or dynamic import of analysed code; sandbox boundaries; prototype pollution via JSON keys (__proto__, constructor).
2. Regex use on large or hostile source (ReDoS), unbounded AST traversal, recursion depth, memory on huge bundles, source-map parsing limits and sourcesContent path handling (traversal when writing recovered sources).
3. Output path safety when materialising recovered files (webpack/asar/source map entry names).
4. Asar/app-bundle unpacking in desktop: traversal, symlinks, size limits.
5. Correctness of provenance and evidence; deterministic ordering; caching key completeness per AGENTS.md performance rules.
6. Layering violations and duplicated decisions between domain and application layers.
7. Heavy test-only or dead code.

SAMPLING STRATEGY:
Rank by size and churn; deep-read ~25 entry-point and boundary files (module loaders, source-map readers, asar readers, writers). Grep `eval\(|new Function|vm\.|__proto__|new RegExp|JSON.parse|writeFile|mkdir` across scope and review hits. Skim the rest by directory listing and spot checks. Record unreached areas.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/06-javascript-desktop-analysis.md using the report format above, then reply with the brief summary.
```

## WS07-mcp-cli-config-surface

Agent type: security-auditor | Priority: P0 | Approx files: 806

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS07 mcp-cli-config-surface review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS07-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS07 mcp-cli-config-surface - MCP server, CLI, contracts, config and setup surface
Priority: P0. Approximate tracked files in scope: 806.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- src/server/**, src/cli/**, src/contracts/**, src/composition/**, src/ports/**, src/config/**, src/resources/**, src/model/**, src/reference/**
- src/application/{environment,investigation,apiContract}/**, src/domain/apiContract/**
- src/*.ts top-level files (cli*.ts, mcpDoctor*, doctorRuntime*, identity.ts, logger.ts, recorded*.ts, generatedPackageMetadata.ts, setupEnvironment.test.ts, homeDirectory.test.ts)
- scripts/rea.mjs, scripts/print-mcp-config.mjs, scripts/plugin-mcp-launcher.mjs, mcp.json, server.json

FOCUS CHECKLIST:
1. MCP surface: tool registration, input schema validation at the boundary, rejection of unknown fields, size limits on arguments, handler-to-contract binding (no catalog-order selection), advertised JSON Schema validity.
2. Authority model: which tools can write files, spawn processes or touch the network; are read-only guarantees (IDA, Ghidra) enforced at the adapter and not only documented; is there a path where a tool argument becomes an arbitrary file read/write or arbitrary executable path?
3. Transport: stdio versus any HTTP/SSE listener, bind address, auth, origin/CORS/DNS-rebinding protections, session handling.
4. Over-budget result delivery (recent upstream change 0e07a3c87): truncation correctness, error paths, information leakage in errors.
5. Setup/registration (rea-agents setup, config editing for clients): config changes additive, idempotent, backed up; atomic writes; no unrelated software installed; path handling for home directory; behaviour on malformed existing config.
6. Logging: secrets in logs, log injection, log file permissions.
7. Config/env handling: settings precedence, env var injection, launch seeds and limits.
8. Error algebra and Result consistency; user-facing text readable for non-developers per AGENTS.md.

SAMPLING STRATEGY:
Read in full: src/server entry and registration modules (`git ls-files src/server | grep -v test`), src/cli.ts, cliOneShot.ts, cliLoader.ts, mcpDoctor.ts, src/logger.ts, src/config (non-test). Sample 10 contracts files for schema style. Grep `z\.any\(|z\.unknown\(|passthrough|JSON.parse|process.env|writeFile|rename|createServer|listen\(` across scope. For src/composition, read the wiring root and spot check. Use `git log --since=60.days --name-only -- src/server src/cli src/contracts` for churn.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/07-mcp-cli-config-surface.md using the report format above, then reply with the brief summary.
```

## WS08-core-domain-application-architecture

Agent type: system-architect | Priority: P1 | Approx files: 1900

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS08 core-domain-application-architecture review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS08-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS08 core-domain-application-architecture - Core domain, application layer and artifacts: architecture and correctness
Priority: P1. Approximate tracked files in scope: 1900.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- src/domain/** EXCEPT subdirs owned by other workstreams (javascript, desktop, native, pe, apple, linux, windows, formatMetadata, managed, il2cpp, pcap, rust, python, evm, gpu, signals, process, zip, iso9660, evtxArchive, compression, firmware, android, apkSignature, apiContract)
- i.e. mainly src/domain/analysisView/** and remaining small dirs
- src/application/** EXCEPT subdirs owned elsewhere (javascript, desktop, native, process, binary, binaryDiagnostics, managed, wasm, decompileDirectory, artifacts, environment, investigation, apiContract)
- src/artifacts/**, src/providers/**

FOCUS CHECKLIST:
1. Layering per AGENTS.md: dependencies flow inward (domain and contracts, provider adapters, application workflows, CLI/MCP adapters). Produce an import-direction check with grep (e.g. src/domain importing from src/application, src/ghidra, src/process, node:child_process) and list violations.
2. Ownership, identity and evidence provenance: single owner per interpretation; consumers using parsed facts rather than reparsing raw source; unknown versus absent.
3. Result/tagged-error algebra consistency; thrown exceptions crossing boundaries; swallowed errors (empty catch).
4. Artifacts store (src/artifacts): path construction, permissions, retention, atomic writes, digest verification, concurrent access, evidence immutability.
5. Caching: key completeness and invalidation (AGENTS.md performance rules); unbounded caches or retained state.
6. Duplicated decisions and parallel representations; dead code (consult knip.json), TODO/FIXME density (`scripts/scan-todos.mjs` shows the convention).
7. Cyclic dependencies and god modules: largest files and highest fan-in.
8. Concurrency bounds and cancellation propagation.

SAMPLING STRATEGY:
Do an architecture-level pass: directory fan-in/fan-out via grep of import lines, then top 40 largest non-test files and 20 most recently churned. Deep-read src/artifacts store core, src/application session/workflow entry points, and src/domain/analysisView core types. Do not attempt to read all 1.9k files; report the sampled set in coverage notes.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/08-core-domain-application-architecture.md using the report format above, then reply with the brief summary.
```

## WS09-other-provider-adapters

Agent type: code-reviewer | Priority: P1 | Approx files: 163

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS09 other-provider-adapters review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS09-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS09 other-provider-adapters - Hopper, IDA, Cutter, Kuna, JEB, Java and other provider adapters plus bridges
Priority: P1. Approximate tracked files in scope: 163.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- src/hopper/**, src/hopperPaths/**, src/ida/**, src/kuna/**, src/jeb/**, src/java/**, src/cutter/**
- bridge/hopper_bridge.py, bridge/test_hopper_bridge.py, bridge/ida/**, bridge/cutter/**
- third_party/jadx-headless-mcp (pointer)

FOCUS CHECKLIST:
1. Bridge IPC for Hopper (Python), IDA (Hex-Rays queries) and Cutter: socket/pipe binding, authentication, private ACLs (see bridge/cutter/test_private_acl.py), message framing, max sizes.
2. Read-only guarantees: IDA analysis must be read-only and never save or close an attached GUI database (AGENTS.md); verify in code.
3. Launching GUI/desktop apps (Hopper, IDA, Cutter): argv, display handling, path discovery, bring-your-own installation.
4. Python bridge scripts: eval/exec, pickle, untrusted JSON, exception handling inside the host application.
5. Path discovery (hopperPaths): env/PATH hijack, world-writable directory trust.
6. Parity of behaviour and error model with the Ghidra provider (shared ports) and drift across providers.
7. Fail-closed integration rule per CONTRIBUTING.

SAMPLING STRATEGY:
Small scope: read every non-test file in bridge/ and the 10 largest per src provider directory; grep spawn/connect/listen/JSON.parse/exec; compare port implementations against src/ports.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/09-other-provider-adapters.md using the report format above, then reply with the brief summary.
```

## WS10-cicd-supply-chain-install

Agent type: security-auditor | Priority: P0 | Approx files: 169

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS10 cicd-supply-chain-install review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS10-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS10 cicd-supply-chain-install - CI/CD, supply chain, release and installer
Priority: P0. Approximate tracked files in scope: 169.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- .github/** (36 workflows, actions, codeql, dependabot, CODEOWNERS)
- .husky/**, .gitmodules, third_party/** (submodule pointers, READMEs), patches/**
- package.json, package-lock.json, release-please-config.json, turbo.json, knip*.json, tsconfig*.json
- install.sh, licenses/**, THIRD_PARTY_NOTICES.md, SECURITY.md, server.json, mcp.json
- scripts/ci/**, scripts/prepack.mjs, scripts/prepare.mjs, scripts/release-*.mjs, scripts/bundle-runtime.mjs, scripts/check-dependency-install.mjs, scripts/run-exclusive.mjs

FOCUS CHECKLIST:
1. GitHub Actions: pull_request_target or workflow_run with untrusted checkout, `${{ github.event.* }}` interpolated into run: blocks (script injection), permissions blocks (least privilege, default write-all), secrets exposure to fork PRs, third-party actions pinned by SHA versus tag, self-hosted runners, caching poisoning (cache-retention.yml), artifacts upload/download trust, OIDC/npm provenance in release.yml, release-recovery and release-abandon authority checks.
2. install.sh: curl|sh patterns, checksum/signature verification, set -euo pipefail, quoting, temp files, privilege use, PATH modification; consistency with AGENTS.md rule that installers do not install unrelated software.
3. package.json: lifecycle scripts (preinstall/postinstall/prepare), bin entries, files allowlist for publish (no secrets, tests, fixtures), engines, overrides; package-lock integrity and registry hosts, git or tarball URL dependencies.
4. patches/release-please patch: scope, provenance and why it is needed.
5. Submodules: URLs, pinned commits, license compatibility, unmaintained upstreams; third_party and licenses inventory accuracy.
6. Dependabot config coverage; CodeQL languages and paths; husky hooks safety.
7. Hardcoded secrets or tokens in repo (grep for key patterns, .env, private keys) including in fixtures and docs.
8. SECURITY.md accuracy; DISCLAIMER and licensing consistency.

SAMPLING STRATEGY:
Read all workflow files (they are small) with `grep -nE "pull_request_target|workflow_run|secrets\.|permissions:|uses: .*@[^0-9a-f]|run:.*\$\{\{" .github/workflows/*.yml` first, then read release.yml, ci.yml, ci-full-pr.yml, pages.yml, release-recovery.yml, release-abandon.yml in full. Read install.sh in full. Read package.json fully and run read-only greps over package-lock.json for `resolved` hosts not registry.npmjs.org and `git+`. Read scripts/ci and release scripts. Secret scan: `git grep -nEI "(AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY|ghp_[A-Za-z0-9]{30,}|npm_[A-Za-z0-9]{30,})"`.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/10-cicd-supply-chain-install.md using the report format above, then reply with the brief summary.
```

## WS11-test-suite-health

Agent type: staff-engineer | Priority: P1 | Approx files: 3288

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS11 test-suite-health review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS11-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS11 test-suite-health - Test suite health and verification gates
Priority: P1. Approximate tracked files in scope: 3288.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- tests/** (acceptance, boundary, composition, conformance, evaluation, fixtures, process-global, support, ciTestSequencer.ts, processOwnershipRunner.ts)
- vitest*.ts, stryker*.mjs
- also src/**/*.test.ts colocated tests as a sample

FOCUS CHECKLIST:
1. Flakiness sources: real timers, sleeps, fixed ports, shared tmp dirs, ordering dependence, process-global state (tests/process-global isolation), network use.
2. Skipped/todo/only: `it.skip`, `describe.skip`, `.only`, `xit`, conditional skips that silently pass in CI; count and list.
3. Assertion quality: tests asserting only 'does not throw', snapshot overuse, wording assertions where structured facts are required by docs/development/testing.md.
4. Hostile-input coverage for the P0 areas (path traversal, archive bombs, injection, redaction, over-budget results, Ghidra bridge framing): which boundary tests exist and which gaps.
5. Fixtures: committed binaries/secrets/large files, licensing, determinism; fixture generation scripts reproducibility.
6. Test config: vitest pools and timeouts, coverage thresholds, mutation config scope (stryker) and whether it covers high-risk modules.
7. CI sequencing (ciTestSequencer.ts) and whether any suites are never run in PR CI (cross-check .github/workflows read-only).
8. Test code hygiene: duplication, helper sprawl, dead tests for removed features.

SAMPLING STRATEGY:
Use counts first: `git grep -cE "\.(skip|only|todo)\(" -- tests src | awk -F: '$2>0'`; sleep/setTimeout usage; listen(0) versus fixed ports; os.tmpdir usage. Then read configs in full, tests/support helpers (126 files, read the 10 largest), and ~20 boundary tests chosen from the P0 areas. Do not read all 3k files; report counts and the sampled list.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/11-test-suite-health.md using the report format above, then reply with the brief summary.
```

## WS12-scripts-docs-website

Agent type: code-reviewer | Priority: P2 | Approx files: 1298

```text
You are a specialist reviewer in a full-sweep review of the repository at /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI; fork z3r0fidev/rea_ghidra of upstream morluto/rea, with this fork focused on Ghidra).

HARD RULES
- Read-only and static analysis only. Do NOT modify any repo file, run npm install, build, run tests, or access the network. Read-only git commands (git ls-files, git grep, git log, git show, git blame) and standard read tools (cat, sed -n, grep, wc, find) are allowed. node_modules is NOT installed, so nothing can be executed.
- The only file you may write is your report (path below). Do not write any other file in the repo. Do not edit TRACKER.md; the main session does that.
- Do not speculate. Every finding must cite real file:line evidence that you actually read, with a short quote or description of the code. If you could not verify something, list it under Coverage notes, not under Findings. Mark confidence if less than certain.
- Read /home/z3r0d3v/projects/rea_ghidra/AGENTS.md first (97 lines) and honour its conventions when judging code (inward dependency flow, tagged error algebra and Result, evidence provenance, fail-closed integration, redaction rules, ephemeral Ghidra DBs, read-only IDA, bring-your-own Ghidra/IDA, additive idempotent config changes).
- The repo is huge (about 10k tracked files, 1.5M lines of TS). You cannot read everything. Follow the sampling strategy below, prioritise by risk, and be honest in Coverage notes about what you did not examine.
- Severity scale: Critical (remotely or trivially exploitable, data loss, or complete invariant break), High (exploitable with realistic preconditions or serious correctness failure), Medium (defence-in-depth gap, plausible bug, notable maintainability risk), Low (minor), Info (observation). Avoid severity inflation; for a local-only tool, consider the realistic threat model: hostile binaries/files being analysed, hostile web content or captured traffic, hostile repository content, and a malicious or confused MCP client/agent.
- Dedupe by root cause: group sibling occurrences under one finding ID with a list of locations.
- Keep the report focused: aim for quality over volume, typically 10 to 40 findings.

REPORT FORMAT (Markdown, exactly these sections in this order)
# WS12 scripts-docs-website review
## Summary
(5 to 12 lines: scope reviewed, overall risk posture, top 3 to 5 issues, counts by severity.)
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS12-001. If a finding needs more than a table cell, add a short subsection below the table titled with the ID.
## Positive observations
(Concrete strengths with file references.)
## Coverage notes
(Files and directories examined in depth, skimmed, and not examined; greps run; limitations; suggested follow-up reviews.)

When finished, reply with a brief (under 15 lines) summary: counts by severity and the top findings, plus the report path.

WORKSTREAM: WS12 scripts-docs-website - Repo scripts, docs, website, examples and assets
Priority: P2. Approximate tracked files in scope: 1298.

SCOPE (paths relative to /home/z3r0d3v/projects/rea_ghidra; use `git ls-files -- <path>` to enumerate):
- scripts/** EXCEPT files owned by WS01, WS02, WS07 and WS10 (mainly scripts/verify/**, scripts/lib/**, scripts/lint/**, scripts/fixtures/**, generate-*.mjs, record-*.mjs, run-*.mjs, verify-*.mjs, *.py website scripts)
- website/** (HTML, JS, locales, public, templates, evidence), docs/**, examples/**, assets/**, README.md, CONTRIBUTING.md, CHANGELOG.md, DISCLAIMER.md
- scripts/website*.py, scripts/prepare-website.py, scripts/test-website*.py, scripts/audit-website-links.py

FOCUS CHECKLIST:
1. Scripts: shell/exec injection, unsafe temp handling, destructive operations (rm -rf, git clean) with unvalidated paths, network downloads without checksum, scripts run in CI with elevated trust.
2. Generated-file ownership: ignored outputs (docs/public/product-catalog.json, skills/) are not committed; generators are deterministic; check-doc-facts correctness.
3. Website: inline scripts, third-party script/CDN includes without SRI, XSS in templates/i18n substitution, unsafe innerHTML, external links rel=noopener, mixed content, CSP absence, locale files integrity (po files), basic SEO hygiene (title/meta/canonical/sitemap/robots) at a light level.
4. Docs accuracy versus code: spot check 10 claims (CLI flags, setting names, limits, provider capabilities, Ghidra read-only claim) against source; broken internal links; stale references; docs describing non-existent files.
5. AGENTS.md and CONTRIBUTING.md consistency with actual scripts in package.json.
6. Examples: runnable, safe defaults, no secrets.
7. Plain-language requirement for onboarding text in README/setup docs.

SAMPLING STRATEGY:
scripts/verify has ~409 files: group by prefix, read 15 largest and any using exec/rm/download; scripts/lib 234 files: read the 10 largest plus any with `child_process|rm|fetch`. Website: read the template and main JS in full, grep `innerHTML|eval|document.write|<script src=|http://`. Docs: spot-check, run grep-based link check on markdown relative links (`git grep -nE "\]\((\.|/)[^)]*\)" -- docs README.md` and verify targets exist with `git ls-files`). Optionally a follow-up seo-optimizer pass on website/ can be scheduled later if warranted.
General aids: risky-pattern greps to run over your scope: exec/spawn/execFile (child_process), path.join/resolve with caller input, fs.rm/rmSync/chmod/symlink/realpath, eval/new Function, unzip/tar/extract, regexes applied to untrusted input (ReDoS), JSON.parse of untrusted input, node:http/fetch/net sockets, process.env passthrough, tmp file creation. Recent churn: `git log --since=60.days --name-only --pretty= -- <scope paths> | sort | uniq -c | sort -rn | head -40`. Prefer boundary files (parsers, loaders, IPC, writers, spawn sites, schema validators) over interior logic.

OUTPUT: write your complete report to /home/z3r0d3v/projects/rea_ghidra/.fork/reviews/2026-11-30-full-review/12-scripts-docs-website.md using the report format above, then reply with the brief summary.
```
