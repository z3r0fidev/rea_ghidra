# WS13 — Ghidra bridge deep review (shared brief)

Follow-up to WS01 (`01-ghidra-provider-bridge.md`), which covered only about 30% of
`bridge/ghidra/ReaGhidraBridge.java`. WS01 already read these lines in depth, so do not re-report them:
290-900, 1040-1330, 1340-1435, 1640-1670, 2165-2232, 4405-4470, 8385-8680, 8800-8830, 9010-9072.
Its findings are WS01-001 to WS01-016. Cite them instead of duplicating them.

Repo: /home/z3r0d3v/projects/rea_ghidra (project `rea`, a TypeScript reverse-engineering MCP server and CLI).
This fork, z3r0fidev/rea_ghidra, is Ghidra-focused. The Java bridge runs inside Ghidra headless. It receives
JSON requests from the TS client over an authenticated loopback socket or Unix socket. Request parameters
ultimately come from an MCP client or agent, which may be confused or malicious. The program under analysis
is a hostile binary.

## Hard rules
- Static, read-only review. Do not modify any repo file. Do not compile, run, npm install or use the network.
  Read-only git and standard read tools are allowed.
- Write ONLY your own report file, at the path given in your assignment. Do not edit TRACKER.md or TASKS.md.
- Read AGENTS.md first. Honour its invariants: Ghidra uses ephemeral databases, never modifies executable
  bytes and drives no GUI; Windows Ghidra P0 has no mutation authority; tagged errors; evidence provenance
  is preserved and partial facts are kept; fail-closed behaviour.
- Every finding must cite real file:line evidence that you read, with a short quote. If you are uncertain,
  state your confidence. If you could not verify something, put it under Coverage notes, not Findings.
- Severity: Critical, High, Medium, Low or Info. Use the threat model above and do not inflate severity.
  Group findings that share a root cause.
- Ghidra API usage cannot be compiled or checked here. Mark API-semantics claims "(API behaviour unverified)"
  unless the code itself makes the behaviour clear.

## Read your assigned line ranges IN FULL
Use `sed -n 'A,Bp'`, in chunks of about 250 lines. Follow calls out of your range only as far as you need
to judge correctness. You must actually read every line in your range. Coverage is the point of this pass.

## Checklist (apply what is relevant to your range)
1. Bounds on untrusted values: sizes, counts, lengths and indices taken from request params or the binary;
   collection growth; recursion depth; loop termination; integer overflow in address and offset math;
   `Address` arithmetic that can wrap.
2. Resource limits: unbounded output or JSON building, decompiler timeouts and cancellation
   (`monitor.checkCancelled`), caches that never evict, per-request memory.
3. Mutation safety: every DB write is inside a transaction; rollback on failure; no write to executable
   bytes; mutation gated by read-only and Windows P0 mode; partial-failure bookkeeping.
4. Parsing of agent-supplied text (C declarations, names, patterns, addresses): injection into the Ghidra
   C parser, ReDoS, unicode and normalization issues, and anything that becomes a type or name in the DB.
5. Correctness: off-by-one errors, null handling, exception swallowing, results that are wrong but labelled
   complete, and evidence that claims more certainty than was computed.
6. Concurrency: decompile-ahead threads, shared mutable state, interaction with the request thread.
7. Error handling: exceptions that leak internals, catch-all blocks that hide failures, tagged error codes.
8. Maintainability hotspots: duplicated logic and methods too complex to verify. Give concrete
   refactor seams.

## Report format (exactly these sections)
# WS13<letter> <title>
## Summary
5 to 10 lines: what you read, overall assessment, top issues, and counts by severity.
## Findings
A table with columns: ID | Severity | file:line | Issue | Evidence | Recommendation
Use IDs like WS13A-001.
## Positive observations
## Coverage notes
Line ranges read in full, anything skipped, and limitations.

When you are finished, reply in under 15 lines: counts by severity, your top findings and the report path.
