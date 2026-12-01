<!-- Template: Bug report · Area: Cutter / Hopper / Ghidra bridges · Interface: provider bridge -->
# Bridge hardening: bound and authenticate before parsing, and don't let unauthenticated peers hold capacity

**Before submitting:** I searched open and closed issues. No credentials or private data are included.

## Observed behavior (source-only finding; not executed)
- **Cutter** (`bridge/cutter/rea_bridge.py:775, 883-908`): the first (hello) frame may be as large as the full command budget before the HMAC check, and capacity is a flat 8 worker slots. An unauthenticated local peer can hold memory and all 8 slots, which blocks the legitimate REA client.
- **Hopper** (`bridge/hopper_bridge.py`, first-frame handling): the first frame is parsed as JSON before the bearer token is checked.
- **Ghidra** (`bridge/ghidra/ReaGhidraBridge.java`, Windows loopback accept loop): connections are accepted serially, so a peer that connects and stalls the handshake delays the authenticated client. The handshake read is bounded; after authentication, `readLine` is not.

## Expected behavior
1. Read a small, fixed-size authentication preamble (for example ≤ 4 KiB) under a short deadline, and verify the token or HMAC before any JSON parsing or slot allocation.
2. Don't count unauthenticated connections against worker capacity.
3. Bound post-authentication line length.

## Impact and scope
This is a local denial of service against the bridge session. No command execution was found; authentication itself holds. On POSIX the Hopper and Ghidra transports are current-user Unix sockets, so the Ghidra and Hopper items mostly apply to Windows loopback TCP and to Cutter.

## Suggested fix
Keep a shared "preauth" helper per bridge language: bounded read → constant-time token check → then parse and dispatch. Add boundary tests with an oversized hello, a stalled hello and a wrong token. These Java-side tests are currently missing (review note WS01-004).

**REA version:** source revision `0e07a3c87`.
