# WS05 browser-network-capture-electron review

## Summary

Scope: static, read-only review of `src/browser/**` (217 files, about 40k non-test lines), `src/captures`, `src/inspector`, `src/electron`, `src/frida`, `src/sqlite`, `bridge/mitmproxy/capture.py`, `third_party/web-network-captures` (README pointer only) and the two `scripts/electron-active-hook*.cjs` files. Nothing was executed (`node_modules` is not installed and mitmproxy is not present on this host).

Overall posture is strong. Loopback-only CDP and Inspector endpoints are enforced by schema, redirects are never followed, and WebSocket frames and discovery bodies are size-bounded. The SQLite worker is hardened (read-only private copy, extensions off, `trusted_schema=OFF`, `query_only`). Credential redaction is structural (the four RFC credential headers plus URL userinfo) and matches the AGENTS.md "do not infer secrecy" rule. The Electron hook retains argument shapes only, and its environment is allowlisted.

Top issues, none Critical or High:
1. WS05-001: unsalted SHA-256 of cookie and storage values is published, which contradicts the project's own "no digest of a credential" rule (Medium).
2. WS05-002: the mitmproxy native decoder redacts by pointer allowlist, so credential-bearing connection-level fields may pass through (Medium, unverified against real mitmproxy).
3. WS05-003: the Frida script `path` is an unrestricted local file read with no size cap, and it can be paired with an arbitrary, possibly plaintext, remote address (Medium).
4. WS05-004 to 006: sandbox opt-out, ambient environment passed to native parsers, and `LD_LIBRARY_PATH` passthrough (Low).

Counts: Critical 0, High 0, Medium 3, Low 3, Info 4.

## Findings

| ID | Severity | file:line | Issue | Evidence | Recommendation |
|---|---|---|---|---|---|
| WS05-001 | Medium | `src/browser/CdpCaptureStorageFingerprints.ts:132-152,438-439,455`; `src/browser/PlaywrightScenarioArtifacts.ts:165-182`; `src/browser/BrowserScenarioSecrets.ts:849-862` | Cookie, localStorage and sessionStorage values, including HttpOnly session cookies, are published as plain unsalted SHA-256 digests. | `value_sha256: ... digest(input.value)` with `digest = sha256Hex(encodedValue(value))`. `fingerprint()` does `createHash("sha256").update(value)` and returns `value_sha256`. The only exception is a declared secret (`redacted-secret`). Cookie is in `TRANSPORT_CREDENTIAL_HEADERS` (`src/domain/explicitSensitiveValues.ts:16`). The HAR path explicitly refuses to keep a digest: `CaptureRedaction.credential` ("without retaining its digest or encoded form", `CaptureRedaction.ts:82`). | Decide one rule. Either omit `value_sha256` for cookie values, since cookies are RFC 6265 transport credentials, or document that fingerprints are deliberate change-detection and accept the guessing and correlation risk for low-entropy session IDs. If digests stay, use a per-run random salt or HMAC key so they work within a run but cannot be correlated or brute-forced offline. Confidence: medium. The rule is partly a policy call. |
| WS05-002 | Medium | `bridge/mitmproxy/capture.py:208-323` (esp. 226-245, 293-301) | The native mitmproxy projection redacts only fixed pointers: header credentials, `request.authority`, `request.path` and URL-typed headers. No other string in the native flow state is checked for userinfo or credentials. | The `transport_value` pointer regex covers only `/(backup/)*request/(path\|authority)`. `credential=` is set only from header names. A mitmproxy flow state also carries connection-level strings, such as the client `proxy_mode` string (an upstream-proxy mode can embed `user:pass@`). That is from memory of mitmproxy 12 and was not verified. `bridge/mitmproxy/test_capture.py` uses fake mitmproxy modules and has no `proxy_mode`, `client_conn` or `server_conn` case. | Verify against real mitmproxy 12.3.1 flow states for connection and proxy fields that carry userinfo. If present, apply `without_userinfo` at those pointers, or add a fixture test with a real native record. State the unredacted-fields caveat in the tool's limitations text. Confidence: low to medium; unverified. |
| WS05-003 | Medium | `src/frida/FridaInstrumentationManager.ts:473-476` (`readFile(source.path)`); `:1231` (`addRemoteDevice`); `src/contracts/fridaToolContracts.ts:36-48` | The Frida `load_frida_script` file mode reads any readable local file with no size cap. The content is handed to `createScript`, which on a remote device is sent over the network. The remote address may be any host, and `certificate` and `token` are optional. | `await readFile(source.path)` has no `stat` or size check. `remoteConnection.address` only passes `isValidFridaRemoteAddress` (a syntax check, no loopback or allow-list). `certificate: z.string().min(1).optional()`. A confused or malicious MCP client can therefore send an arbitrary local file's bytes to an arbitrary host, possibly unencrypted. Script content also appears in compile-error text (line and column). | Cap the script file size. Consider requiring a regular file. Warn or refuse when `remote.address` is non-loopback and no `certificate` is given. Document in the tool contract that script bytes leave the host. Per AGENTS.md, injection needs a maintainer scope decision, so this may be an accepted trust model; the file-exfiltration path should still be made explicit. |
| WS05-004 | Low | `src/browser/ChromiumSandbox.ts:13-14`; `src/browser/PlaywrightScenarioBrowser.ts:1023,1054` | `REA_BROWSER_NO_SANDBOX=true` launches Chromium without its sandbox against hostile web content. Android always runs without it. | `chromiumSandboxEnabled = platform !== "android" && environment[...] !== "true"`. | Keep it as a host-owner opt-out. Record the sandbox state in the evidence limitations of any scenario that ran unsandboxed. Confidence: high that the behaviour is as described; low impact. |
| WS05-005 | Low | `src/captures/TsharkCaptureProvider.ts:247-250`; `src/sqlite/SqliteDatabaseWorkerExecution.ts:254-271`; `src/browser/history/HistoricalCaptureDecoder.ts:249-254` | Native and hostile-file parsers (tshark dissectors, the mitmdump Python decoder, the SQLite worker) run with the full ambient environment of the REA process. Only `NODE_OPTIONS` is removed. | tshark gets `hostEnvironment: { ...this.environment, WIRESHARK_CONFIG_DIR }`. The SQLite worker gets `request.environment` minus `NODE_OPTIONS`. The mitmdump decoder gets `selectedEnvironment` plus `UV_THREADPOOL_SIZE`. tshark's own limitation text says "Resource ceilings do not constitute an OS sandbox". Nothing is persisted, so this is consistent with AGENTS.md. | Least privilege: allowlist the variables these children need, as the Electron and browser launchers already do (`safeElectronEnvironment`, `allowedBrowserEnvironment`). An exploited dissector would otherwise inherit tokens present in the environment. |
| WS05-006 | Low | `src/browser/PlaywrightScenarioBrowser.ts:395-405` | The browser environment allowlist passes `LD_LIBRARY_PATH` and `DBUS_SESSION_BUS_ADDRESS` into the launched Chromium. | The `allowed` list includes both names. A polluted `LD_LIBRARY_PATH` changes which libraries the browser loads. | Pass `LD_LIBRARY_PATH` only if the selected executable needs it, or document why it is required. Confidence: medium; the value is host-supplied and trusted. |
| WS05-007 | Info | `scripts/electron-active-hook-boundaries.cjs:264-299,380-402`; `src/browser/PlaywrightElectronActiveProvider.ts:187-205` | The Electron active capture executes the target Electron application with `-r hook`. The hook blocks only shell effects, permission prompts, downloads, window.open and a few app-level effects. `child_process.*` and `process.dlopen` are recorded but pass through. | `patchChildProcess` calls `original.apply` after recording. `patchNativeAddonLoading` calls `original.call` after hashing. `docs/guides/javascript/electron-observation.md:170` already says lifecycle ownership "does not make it a sandbox". | Keep the docs. Make sure the tool contract and results use "observed" and not "blocked" for child processes and addons. The hook runs in the application's own realm, so it is bypassable by the target and is not a security boundary. |
| WS05-008 | Info | `scripts/electron-active-hook.cjs:1307-1314`; `src/browser/PlaywrightElectronActiveProvider.ts:187-205` | The launched app opens `--inspect=0` and `--remote-debugging-port=0` on an ephemeral port. Other local processes of the same host could attach during the capture. | Standard Playwright Electron behaviour. The argv handoff is verified against a SHA-256 plan (`restoreApplicationArgv`). | Accept for a local-only tool. Optionally note in docs that the ports are reachable by other local users for the capture window. |
| WS05-009 | Info | `bridge/mitmproxy/capture.py:475` | The reply file is written with `Path.write_bytes` (default umask, no `O_EXCL` or `0600`), unlike the neighbouring CPU record (`0600`, `O_EXCL`). | The parent root is created by `PrivateRuntimeRoot` (mkdtemp, 0700), so exposure is limited to the private root. | Cosmetic. For consistency, create it with `os.open(..., 0o600)`. |
| WS05-010 | Info | `src/browser/CdpEndpoint.ts:287-297`; `scripts/electron-active-hook.cjs:1265,1338,1394` | Raw exception messages are recorded as evidence (hook errors, `endpointFailure` causes). These are not passed through the sensitive-value redactor in the hook. | `cause instanceof Error ? cause.message : String(cause)` is stored by `recordRuntime`. Messages from an arbitrary Electron app could contain app-level secrets. | Low risk, since the project deliberately does not infer secrecy. If the Electron capture gains a `sensitive_values` input, route hook error text through the same redactor. |

No finding needed a longer subsection.

## Positive observations

- Loopback-only CDP and Inspector. `browserEndpointSchema` and `browserObservationEndpointSchema` (`src/domain/browserObservation.ts:71-170`) accept only `127.0.0.1` or `::1` literals, an explicit port, no userinfo, no query or fragment, and a root path. `isLiteralLoopbackHostname` has no `localhost` or DNS name, which removes rebinding.
- Reported WebSocket URLs are not trusted. `safeCdpWebSocketEndpoint` (`CdpEndpoint.ts:386-414`) and `validatedInspectorWebSocket` (`V8InspectorEndpoint.ts:86-115`) require the `ws:` scheme, the same port as the endpoint, no userinfo, no query or fragment, and a fixed path family. They then overwrite the hostname with the trusted endpoint host.
- Discovery HTTP (`readCdpJson`, `CdpEndpoint.ts:465-585`) uses `node:http` GET only, never follows redirects, caps at 8 MiB, enforces a deadline, checks UTF-8, and destroys the response and request on failure.
- CDP commands go through an allowlist with per-command result schemas (`protocol/CdpCommands.ts`, `assertCdpCommand` in `CdpConnection.ts`). The WebSocket has `maxPayload`, `perMessageDeflate: false` and a handshake deadline. The V8 inspector provider sends only `Runtime.enable` and `Debugger.enable` (`V8InspectorProvider.ts:417-418`).
- Redaction is structural and consistent across HAR, qlog, mitmproxy and live Playwright network capture. It uses one header set (`explicitSensitiveValues.ts:16`) and WHATWG-aware userinfo stripping (`parseRecordedTransportUrl`, `capture.py:56-205`). Credential values are dropped, not hashed (`CaptureRedaction.ts:82`, `PlaywrightNetworkContent.ts:156-172`). Property names that contain declared secrets are omitted with the subtree validated (`HarCapture.ts:296-312`, `capture.py:313-318`). This matches the "do not infer secrecy" rule.
- mitmproxy bridge. Run with `--no-server`, a private `confdir`, an absolute caller-supplied binary and a version pin (`MitmproxyCaptureAdapter.ts:47-81`, `capture.py:326-328`). The decoder applies `RLIMIT_AS`, `RLIMIT_CPU`, `RLIMIT_FSIZE` and core-dump disabling, with inherited limits never raised (`capture.py:369-375,447-457`). `BoundedReader` rejects declared lengths beyond the file before the upstream parser allocates (`capture.py:36-44`). The request and snapshot files are `0600` with `wx` flags (`HistoricalCaptureDecoder.ts:228-247`).
- SQLite. `DatabaseSync` is opened `readOnly`, `allowExtension: false`, `enableDoubleQuotedStringLiterals: false`, with `length` and `sqlLength` limits, `PRAGMA trusted_schema=OFF; query_only=ON; mmap_size=0; cell_size_check=ON` (`SqliteDatabaseInspection.ts:1128-1155`). The query is built only with `quoteIdentifier` and bound parameters. A private snapshot is acquired with stable-file checks and the worker runs in an owned process with a 256 MiB heap cap and `0600` request and reply files (`SqliteDatabaseWorkerExecution.ts:236-271`, `SqliteDatabaseWorker.ts:75`). Views, triggers and virtual tables are never executed.
- Electron hook. It uses a captured-builtin pattern against prototype tampering (`electron-active-hook.cjs:1-30`), retains argument shapes rather than values (`shape()`, `argument_shape_values`), and enforces a 16 MiB retention budget. The environment is allowlisted (`safeElectronEnvironment`, `PlaywrightElectronActiveProvider.ts:460-495`). The launch plan is bound by a SHA-256 handoff and the process group is swept on cleanup. Fuse and ASAR reading is done on bounded regular files with `lstat` and symlink-hop limits (`ElectronFusePath.ts`).
- Source-map fetching (`WebSourceMapFetcher.ts:1030-1090,1611-1627`) requires an exact caller-supplied origin allow-list, forbids userinfo, uses `redirect: "manual"` with per-hop re-approval and loop detection, and sets `credentials: "omit"` and `referrerPolicy: "no-referrer"`.
- Browser scenarios are limited to http(s) (`browserScenarioValues.ts:47`) and request steps stay on the start origin (`browserScenario.ts:156-175`). The profile directory is 0700 and removed under a retained cleanup lease. Downloads are off (`acceptDownloads: false`). Sandbox is on by default.

## Coverage notes

Examined in depth (full or near-full read):
- `bridge/mitmproxy/capture.py`
- `src/browser/CdpEndpoint.ts`
- `src/inspector/V8InspectorEndpoint.ts`
- `src/inspector/nodeDiscoveryPath.ts`
- `src/sqlite/SqliteDatabaseWorker.ts`
- `src/sqlite/SqliteDatabaseLimits.ts`
- `src/sqlite/SqliteDatabaseWorkerExecution.ts`
- `src/browser/history/MitmproxyCaptureAdapter.ts`
- `src/browser/history/CaptureRedaction.ts`
- `src/domain/browserObservation.ts` (endpoint and sanitize sections)
- `scripts/electron-active-hook-boundaries.cjs` (patch sections)
- `scripts/electron-active-hook.cjs` (header, argv handoff, install and snapshot sections, lines 1-120 and 1230-1436)
- The `connect` and `waitForOpen` sections of `src/browser/CdpConnection.ts`

Examined in part (key sections or targeted greps):
- `src/sqlite/SqliteDatabaseInspection.ts` (open, pragma, row-read and quoting paths)
- `src/sqlite/SqliteDatabaseSnapshot.ts` (first 200 lines)
- `src/frida/FridaInstrumentationManager.ts` (load script, remote, sanitise and cleanup sections)
- `src/frida/FridaMessageCapture.ts` (first 120 lines)
- `src/browser/PlaywrightElectronActiveProvider.ts` (launch, environment, cleanup)
- `src/browser/PlaywrightScenarioBrowser.ts` (launch, environment, profile)
- `src/browser/network/PlaywrightNetworkContent.ts` (header and body capture)
- `src/browser/history/HarCapture.ts` (projection)
- `src/browser/WebSourceMapFetcher.ts` (fetch, redirect and approval functions)
- `src/captures/TsharkCaptureProvider.ts` (command construction and execution)
- `src/electron/ElectronFusePath.ts` and `ElectronFuseReader.ts` (path admission and limits)
- `src/browser/CdpCaptureStorageFingerprints.ts` and `PlaywrightScenarioArtifacts.ts` (fingerprints)

Skimmed or only grepped, not examined line by line:
- Most of the remaining 190 `src/browser` files: `CdpObservationSession`, `CdpTargetSessionOwner`, `CdpPageCapture`, `CdpCaptureEventHandlers`, `PlaywrightScenarioEvents`, `PlaywrightScenarioStorage`, `PlaywrightScenarioServiceWorkers`, `BrowserScenarioSecrets` (only the `fingerprint` function), `WebBundleAnalysisWorker`, `IsolatedWebBundleAnalyzer`, `history/protobuf/*`, `history/QlogCapture`, `history/SazCapture`, `modules/*`
- `src/inspector/V8InspectorProvider.ts` and `V8InspectorCaptureProjection.ts` (only the connect and send path)
- `src/electron/ElectronFuseProvider.ts`
- `src/frida/FridaBindingReadiness.ts`
- `src/captures/parsePacketOutput.ts` and `parseFieldDiscovery.ts`

Not examined: `src/browser/ElectronFileScope.ts` (ASAR and symlink TOCTOU), the SAZ ZIP extraction code (zip-bomb and path-traversal handling), `PrivateRuntimeRoot` and `ArtifactResourceScope` internals, `BrowserScenarioSecrets` redaction engine correctness (863 lines), and all `*.test.ts` files.

Greps run:
- `git grep -nE "redact|Authorization|Cookie|password|token|secret|bearer"` equivalent (case-insensitive over scope)
- `child_process|spawn\(|execFile|eval\(|new Function|chmod|mkdtemp|tmpdir|\.listen\(|remote-debugging|--inspect|ELECTRON_RUN_AS_NODE|NODE_OPTIONS`
- `loopback|127.0.0.1|localhost`
- CDP command usage (`Runtime.evaluate`, `Page.navigate`, `Browser.close` and others)
- `isTransportCredentialHeader`
- SQLite pragma, extension and `prepare` usage
- `git log --since=60.days` churn: mostly `WebSourceMapFetcher.ts` (68 touches) and repository-level scripts

Limitations:
- Static reading only. mitmproxy 12.3.1, Frida, Playwright and Node's `node:sqlite` were not available, so WS05-002 (state field names), the `limits` API behaviour and the Frida remote TLS behaviour rest on reading code and memory of upstream behaviour.
- No fuzzing or ReDoS evaluation of the regexes in `CdpEndpoint.ts` (`sanitizeTargetUrlAlias` builds a regex from target-reported host and path, escaped, bounded by the 8 MiB discovery body) or `capture.py`.

Suggested follow-up reviews:
- Verify the mitmproxy native state schema for credential-bearing connection fields (WS05-002).
- Review `ElectronFileScope.ts` and ASAR handling.
- Review SAZ and ZIP extraction in `src/browser/history/SazCapture.ts`.
- Review `BrowserScenarioSecrets` redaction coverage, which belongs with the secrets and redaction workstream.
- Review `src/process/*` for the ambient-environment defaults (WS05-005).
