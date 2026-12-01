<!-- Template: Bug report · Area: Ghidra / Hopper / MCP contracts · Interface: MCP + CLI -->
# `read_bytes` has no upper length bound (Ghidra, Hopper, contract)

**Before submitting:** I searched open and closed issues. No credentials or private data are included.

## Observed behavior (source-only finding; not executed)
`read_bytes` accepts a `length` up to `Number.MAX_SAFE_INTEGER` and buffers the whole result before any reply cap applies:

- **Contract:** `src/contracts/hopperMemoryContracts.ts:33-37` has `length: z.int().min(1).default(256)` with no `.max()`. `src/ghidra/GhidraInventoryValues.ts:90-94` admits up to the same safe-integer maximum.
- **Ghidra bridge:** `bridge/ghidra/ReaGhidraBridge.java:1074-1111` (`readMemoryBytes`) accepts `length <= 9007199254740991` and appends 64 KiB chunks to an unbounded `ByteArrayOutputStream`. The loop runs across contiguous initialized blocks, so output is bounded only by the program's initialized memory.
- **Hopper bridge:** `bridge/hopper_bridge.py:1401-1431` builds the full hex string on Hopper's Python thread before the TypeScript reply cap can refuse it.

## Reproduction
Source-only. Open a large target (hundreds of MB initialized) in a Ghidra session, then call `read_bytes` with a large `length`. Not run.

## Expected behavior
`read_bytes` should refuse a `length` above a documented maximum that is aligned with the agent result budget, with a typed refusal, before any bytes are read. The bridges should enforce the same maximum again (defence in depth).

## Impact and scope
- **Ghidra:** the bridge JVM can exhaust its heap (`-Xmx2g`). I found no per-request `OutOfMemoryError` handling, so the session likely ends, and with it any unsaved owned-session state. This is inferred, not observed.
- **Hopper:** a long block of Hopper's single Python thread, plus a large memory spike.

## Analysis / suggested fix
Add `.max(READ_BYTES_MAX)` in the shared contract (for example 1–16 MiB, or derived from the agent result budget). Mirror it in `readMemoryBytes` and `hopper_bridge.py`. Add boundary tests at max and max+1.

**REA version:** source revision `0e07a3c87` · **Platform:** any.
