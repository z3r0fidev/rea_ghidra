# WS06 javascript-desktop-analysis review

## Summary

Scope: about 844 tracked files, of which 388 are tests and 15 are build-excluded `*.fixture.ts` files. The paths were `src/javascript`, `src/domain/javascript`, `src/application/javascript`, `src/desktop`, `src/domain/desktop`, `src/application/desktop`, and the `third_party/wakaru` submodule pointer (gitlink `8219bf5`, not checked out). I read about 25 boundary files in depth and ran the risky-pattern greps over the whole scope. This was static review only; nothing was built or run.

Risk posture: low. No Critical or High findings. Hostile JavaScript is never executed. It is parsed as inert text in a separate, heap-limited worker process, and source maps are decoded in an owned codec process. Wakaru is run under `prlimit` with output allowances, its report is validated against an inventory of its staging output, and publication goes through `SafeOutputTree`. Desktop state readers, the zip view, secret files and the generated shell and Python code all quote and validate carefully. Prototype pollution is handled consistently with null-prototype dictionaries and `Object.hasOwn`.

Top issues:
1. WS06-001 (Medium): quadratic-backtracking trim regexes run over attacker-controlled strings in `fetch("<huge whitespace>x")` literals and in an HTML `type` attribute.
2. WS06-002 (Low): Wakaru's staging tree is fully re-walked every 100 ms while it runs.
3. WS06-003 (Low): `renderElectronLaunchScript` interpolates a value into a single-quoted shell string with no quoting. It is safe only because of a distant schema regex.
4. WS06-004 (Low): a worker stack overflow is reported as a memory resource failure, so the remediation is wrong.
5. WS06-005 (Low): source-map point evidence repeats the whole `sourcesContent` text for every equal-position match.

Counts by severity: Critical 0, High 0, Medium 1, Low 6, Info 3.

## Findings

| ID | Severity | file:line | Issue | Evidence | Recommendation |
|---|---|---|---|---|---|
| WS06-001 | Medium | `src/domain/javascript/javascriptHostRequestRefusals.ts:30-31`; sibling `src/domain/javascript/htmlArtifactReferences.ts:76` | Trim regexes with a trailing `+$` alternative backtrack quadratically on a long run that is not followed by end of input. The input comes from analysed code. | `carriesCredentials` runs `url.replace(/^[\u0000- ]+\|[\u0000- ]+$/gu, "")`. `fetchRefused` (line ~108) calls it on any string-literal first argument of a call node. `javaScriptType` (`htmlArtifactReferences.ts:76`) runs `typeString.replace(/^[\t\n\f\r ]+\|[\t\n\f\r ]+$/gu, "")` on an HTML `<script type>` value. A literal of N spaces followed by a non-space makes V8 retry from every start offset, so work is O(N^2). The only bound I found is the worker's heap and timeout. I did not find a per-literal length cap. I did not run the regex (confidence: medium-high). | Replace both with an index scan (strip leading and trailing code units `<= 0x20`) or `String.prototype.trim` plus an explicit character check. Add a regression test with a 1 MiB whitespace literal. Run the same sweep over the other `.replace(/…+$/)` call sites; the ones I checked in this scope are bounded. |
| WS06-002 | Low | `src/javascript/recovery/WakaruCommand.ts:~236-247` (poll loop); `src/javascript/recovery/RecoveryFiles.ts:inventoryRecoveryFiles` | The whole staging tree is re-inventoried (`opendir` plus `lstat` per entry, up to `outputEntries` = 10000) on every 100 ms poll for the full Wakaru run, which can last minutes. | `while (!(await supervisor.waitForOutputClose(100))) { …; if (context.staging !== undefined) await inventoryRecoveryFiles(context.staging, …) }`. The inventory is the only enforcement of the entry and byte output limits during the run. Separately, the engine binary (up to 128 MiB) is hashed twice per recovery: `WakaruCommand.ts` (`fingerprintRecoveryFile` in `resolveWakaruCommand`) and `WakaruExecution.ts` (`currentEngine`). | Poll at a back-off interval (for example, grow from 100 ms to 1 s), or poll only when the previous walk found growth. Keep the final walk. `prlimit` already caps `file_bytes` and the address space, so a coarser cadence loses little. The double engine hash is a deliberate integrity check; keep it, and note it as the dominant fixed cost for small inputs. |
| WS06-003 | Low | `src/domain/desktop/appBuild.ts:365-370` (`entry='${entry}'`) and `:~437` (`"""${entry} …`) | `renderElectronLaunchScript` and the module docstring interpolate `entry` raw into a single-quoted shell assignment and a Python triple-quoted docstring. Safety depends only on the `desktop_entry` regex in the schema at `appBuild.ts:~125`. | The same file quotes properly elsewhere (`appBuild.ts:443` uses `shellQuote(entry)`). `appDownloadInstall.ts:106-111` (`word`) re-validates at the emit site and throws. Today `renderBuildBundle` is typed to take the parsed `BuildRequest`, and the regex `^[A-Za-z0-9][A-Za-z0-9._\x2d]*$` excludes quotes and backslashes, so there is no current exploit. | Use `shellQuote(entry)` (or the `word()` pattern) and `docText`-style escaping at the render sites, so injection safety is local to the emitter and survives a future schema change. This follows AGENTS.md on unclear ownership and duplicated decisions. |
| WS06-004 | Low | `src/javascript/analysis/JavaScriptAnalysisWorkerServer.ts:~360-380` (`catch` in `analyzeJob`) with `src/domain/parseFailure.ts:185-188` | A stack overflow in the parser or analysis (hostile deeply nested source) is classified as `host-capacity` and sent as `reason: "resource", resource: "memory"`. The cause is call-stack depth, not heap. | `const hostLimit = isHostLimitFailure(cause)` is true for both `"stack-overflow"` and `"host-capacity"` (`parseFailure.ts:185-188`). The frame is `resource: cause instanceof AnalysisResourceConstraintError ? cause.resource : hostLimit ? "memory" : null`. The parent's remediation for a memory resource (raise `max_heap_mb`) will not help a stack overflow. | Pass the `hostRangeErrorKind` through so a stack overflow gets a distinct resource or reason with accurate remediation. The fail-closed behaviour is correct as it stands, since it never becomes evidence about the input. |
| WS06-005 | Low | `src/javascript/sourceMaps/TraceSourceMap.ts:~215-250` (`originalMatch`) | Every matched segment embeds the full decoded `sourcesContent` string (`text: declaration.content`) and the output-budget check re-serialises it. Equal-position segments that share one source repeat the text, and each `JSON.stringify(match)` costs O(content size). | `bytes += Buffer.byteLength(JSON.stringify(match)) + 1;` per match; `content: { state: "embedded", text: declaration.content, … }`. Bounded by `outputBytes` (32 MiB) and `mapBytes` (8 MiB), but it is the opposite of AGENTS.md's smallest-sufficient-answer rule. | Return the content once per source (keyed by `flattened_source_index`), or return a bounded excerpt around `original_position` with the digest and byte count. Account for size from the digest and byte count rather than by re-stringifying. |
| WS06-006 | Low | `src/desktop/HomeStateWalker.ts:~100-135` (`readdir(directory.path)` then `listDirectory`) | `maxEntries` is enforced only after `readdir` has loaded and `join`ed every name in a directory. An analysed app that fills a state directory with millions of files drives memory before the cap applies. | `names = await readdir(directory.path)` followed by `names.map(join).filter(…)` over the full list; the cap is checked per path inside the batched loop. | Use `opendir` and stop at the remaining budget, or `readdir({ withFileTypes })` with an early cut. The walk is otherwise well bounded (no symlink follow, same-device only, truncation reported). |
| WS06-007 | Low | `src/javascript/recovery/WakaruReport.ts:94` | The Wakaru stdout report is read with raw `JSON.parse`, while the sibling provenance file goes through `safeParseUtf8Json` (`WakaruReport.ts:~96`). The two producer outputs get different handling. | `reportSchema.parse(JSON.parse(execution.stdout))`. The output is an engine-controlled string that is already capped at `reportBytes` (8 MiB) and verified against the staging inventory, so this is a consistency point and not an exploit. | Use the same strict, owned boundary parser for both. |
| WS06-008 | Info | `src/desktop/DesktopApplicationSession.ts:~282-292` (`applicationEnvironment`) | The desktop application launched for capture inherits the whole REA process environment except `AGENTENV_*`. | `Object.entries(environment).filter(([name]) => !name.startsWith("AGENTENV_"))`. The comment documents that choice, and the capture is deliberate target execution. Other credentials in the ambient environment (API keys, `REA_*` provider settings) reach the analysed app. AGENTS.md does not forbid inheritance, only persisting it. | Confirm that this matches the maintainer's target-execution scope decision. If it is intended, document it in the capture guide; otherwise consider an allowlist. No change is needed to satisfy AGENTS.md. |
| WS06-009 | Info | `src/application/javascript/ElectronActiveObservationService.ts:~120-195` | `capture_electron_scenario` admits any executable regular file as `executable_path` and does not relate it to `application_path`. Enforcement is left to the provider in `src/browser/Playwright*` (WS other). | `resolveExecutablePath` checks only `isFile()` and `X_OK`; `canonicalizeInput` only `realpath`s the three fields. A post-run check at `~230` confirms the provider did not swap the selected paths. The tool appears in `src/contracts/destructiveTools.baseline.json`. | Follow up in the browser or provider review that the active launcher enforces the same fail-closed, scope-approved launch rules. |
| WS06-010 | Info | `src/javascript/recovery/WakaruCommand.ts:~175-185` | The Wakaru child receives the host environment as `hostEnvironment` plus a small `env` override. | `hostEnvironment: context.environment` (a `snapshotEnvironment` copy of `process.env`). I did not read `spawnOwnedProviderProcess` to see whether it filters. | Follow-up item; see Coverage notes. |

## Positive observations

- **Untrusted JavaScript is never executed.** `eval|new Function|node:vm` hits in scope are all analysis targets or prose. Examples are `src/domain/javascript/electronStaticAnalysisDynamicCode.ts` (it records `vm.Script` sites) and `src/application/javascript/ElectronBoundaryGraphDynamicCode.ts`. The only dynamic `import()` in scope is in a generated launch script string (`src/domain/desktop/appBuild.ts:395`), and it loads REA's own pinned module.
- **Worker isolation.** `src/javascript/analysis/JavaScriptAnalysisWorker.ts` and `JavaScriptAnalysisWorkerServer.ts` run analysis in an owned child process with:
  - a validated heap and timeout range (`:~270-285`);
  - bounded control lines with schema-checked frames (`readBoundedControlLines`, `javaScriptWorkerMessageSchema`);
  - UUID job ids, so file names under the private root cannot traverse (`JavaScriptAnalysisWorkerProtocol.ts:29,51`);
  - digest-verified source (`sha256Hex(source) !== request.text_sha256`);
  - a static-reuse cache bounded to 1/8 of the V8 heap, with a key covering container digest, path, text digest, precision and allowance (`javaScriptStaticReuseKey`).
- **Stack and memory exhaustion fail closed.** `parseFailure.ts` classifies a host stack overflow or capacity failure as "never evidence about the input" (`:185`).
- **Prototype pollution is handled systematically.**
  - `src/application/javascript/JavaScriptJsonDocuments.ts:~125-160` copies named package fields only through `Object.hasOwn`/`Reflect.get` into an `Object.create(null)` record.
  - `src/domain/desktop/stateFormats.ts:395` (`plainRecord`) and `desktopEntry.ts:417` keep `__proto__` as data.
  - Many `__proto__` and `constructor` write paths are modelled in the semantic layer.
- **Wakaru integration is tight.**
  - The command must be an absolute `REA_WAKARU_COMMAND`, is fingerprinted before and after, and path identity is re-asserted around every run (`WakaruExecution.ts:~60-75`).
  - It runs under `prlimit` with address-space, file-size and CPU caps (`WakaruCommand.ts:~155`).
  - The host is Linux x64 only, with no install step (consistent with bring-your-own).
  - Inputs are snapshotted with `O_EXCL`/0600 into a private `mkdtemp` root and bounded by `RECOVERY_LIMITS.inputBytes` (`RecoveryFiles.ts:~190-290`). Backslashes are rejected and NFC spelling is enforced.
  - The report must match the staging inventory exactly, so module names are checked against the observed file set. Each name is normalised, `.js|.mjs|.cjs`, and registered in `ArtifactPathRegistry` (`WakaruReport.ts:validateModuleSet`).
  - The staging inventory refuses symlinks and special files (`RecoveryFiles.ts:inventoryRecoveryFiles`).
  - Publication writes through `SafeOutputTree` with a rollback on failure (`WakaruProvider.ts`, `WakaruPublication.ts`).
  - Cleanup ownership is retained and retried (`WakaruCleanupFailure`, `AnalysisCleanupLease`).
  - Provenance ranges are validated as half-open UTF-8 byte ranges on code-point boundaries (`validateRanges`).
- **Source-map handling is sound.** `src/javascript/sourceMaps/SourceMapCodecProcess.ts` and `TraceSourceMap.ts` run the decode in a dedicated process and use stable bounded reads. They admit maps against explicit limits (8 MiB map, 262144 rows, segments and records, section depth 64, 192 MiB heap, 32 MiB output). Embedded content is reported with a digest and never fetched or executed. Recovered sources are not written to disk by source name in this scope.
- **Desktop state readers are defensive.**
  - `DesktopZipView.ts` and `zipDirectory.ts` scan the central directory a record at a time, keep only the first N records, and refuse encrypted, unknown-method, oversize, high-ratio and over-budget entries (`zipEntryRefusal`). Nothing is extracted and nested archives are not opened.
  - `BuildSecretFiles.ts` uses `O_NOFOLLOW|O_NONBLOCK`, owner and mode checks, `O_EXCL`+link publication and `0700` directories.
  - `HomeStateWalker.ts` uses `lstat` only, stays on one device, and reports truncation and unreadable counts.
- **Generated shell and Python are quoted.** `shellQuote`, `py = JSON.stringify` and `pythonLiteral` are used consistently (`appExport.ts:launchCommand`, `:644`, `appTaskPython.ts:435`). Download paths are fixed (`vendor/app.AppImage`) and archive paths forbid leading dots (`appDownloadInstall.ts:archivePathSchema`). The comment on `docText` shows deliberate neutralisation.
- **Layering is clean.** `src/domain/javascript/**` and `src/domain/desktop/**` import no application, provider, composition or process modules. The only Node imports are `node:path` (`posix`/`win32`), one `isAbsolute`, and a script string. Fixtures are excluded from the build (`tsconfig.build.json:9`).
- **Cache and regex hygiene.** `hostIdentity.ts` caches compiled patterns in `WeakMap`s keyed on the identity object. `namesApp` (`DesktopTaskExport.ts:~500`) escapes user text before compiling it.

## Coverage notes

**Examined in depth:**
- `src/javascript/recovery/*` (RecoveryFiles, WakaruCommand, WakaruExecution, WakaruProvider, WakaruPublication, WakaruReport)
- `src/javascript/analysis/JavaScriptAnalysisWorkerServer.ts` and `JavaScriptAnalysisWorker.ts` (constructor, framing, 200-330)
- `src/javascript/sourceMaps/SourceMapCodecProcess.ts`, `TraceSourceMap.ts` and the head of `SourceMapCommand.ts`
- `src/application/javascript/ElectronActiveObservationService.ts`, `JavaScriptArtifactReconstruction.ts` (input resolution), `JavaScriptJsonDocuments.ts`
- `src/application/desktop/DesktopBuildBundle.ts`, `DesktopExportFiles.ts` (`writeFiles`), `DesktopApplicationState.ts` (`withStaged`), `DesktopTaskReaders.ts`, `DesktopZipView.ts`
- `src/desktop/HostFileRead.ts`, `HomeStateWalker.ts`, `BuildSecretFiles.ts`, `SolveSandboxRoot.ts`, `AgentEnvComputerHelper.ts` (`removeSandbox`, spawn), and the `launch` section of `DesktopApplicationSession.ts`
- `src/domain/desktop/appBuild.ts`, `appExport.ts` (`launchCommand`), `appDownloadInstall.ts`, `appTaskPython.ts` (`pythonLiteral`), `zipView.ts`, `zipDirectory.ts`, `stateFormats.ts` (parts), `hostIdentity.ts`, `desktopEntry.ts` (regex definitions)
- `src/domain/javascript/javascriptHostRequestRefusals.ts`, `htmlArtifactReferences.ts`

**Skimmed or spot-checked:** the `src/domain/javascript/*` semantic and static-analysis files (about 400, only via greps), `JavaScriptArtifactPathResolution.ts` (regexes only; it resolves paths in memory), and `src/application/desktop/*` capture, witness and export orchestration.

**Not examined:**
- the bulk of the `src/domain/javascript` semantic engine and the `src/application/javascript` graph builders (recursion-depth behaviour is covered only by the stack-overflow classification path)
- `AgentEnvComputer.ts`, `BuildComputerController.ts`, `DesktopBuildComputers.ts` and `DesktopBuildWitness*.ts` internals
- the AptRepository, DebianPackage, Dconf and X11 observers
- all 388 test files (their quality and coverage were not assessed)

**Greps run** (scope-wide, tests excluded):
- `eval(|new Function|node:vm|__proto__|import(`
- `new RegExp`
- `writeFile|mkdir|child_process|spawn|execFile|symlink|realpath|rmSync|.rm(|createWriteStream|path.(join|resolve)`
- `sourcesContent|sourceRoot`
- `JSON.parse(`
- `Math.random|Date.now|new Date(|randomUUID`
- regex-literal `.replace/.match/.split/.matchAll/.exec` calls, and a `[+*]$/` ReDoS sweep
- domain-layer import-direction greps

**Limits and unverified points:**
- `node_modules` is absent, so nothing was run, including the WS06-001 regex timing.
- Whether `zip.js` 2.25.0 enforces the actual inflated size against the declared `uncompressedSize` could not be verified. `DesktopZipView.ts:readEntry` relies on that ("checked against its CRC-32 and declared size, which bounds them"). `zipEntryRefusal` trusts the declared size. I recommend a test with a lying header.
- Per-literal and per-file source-size caps for hostile JavaScript live outside scope, in `src/artifacts` and `src/resources`. They affect the impact of WS06-001.
- `third_party/wakaru` is a gitlink pointer, so the Wakaru source and revision binding (`WAKARU_RELEASE.revision`) were not audited.
- **Asar listing and extraction** lives in `src/artifacts/Asar*.ts` and `DesktopApplicationReader.ts`, outside this scope. Within scope, JavaScript analysis reads asar and directories only through the artifact reader and never writes unpacked files. The asar traversal, symlink and size checks belong to a separate artifact-reader review.
- `spawnOwnedProviderProcess` and `snapshotEnvironment` (`src/process`) were not read, so WS06-010 remains open. The Playwright Electron active launcher (`src/browser`) was not read either, so WS06-009 remains open.

**Suggested follow-ups:**
1. WS for `src/artifacts` and `src/resources` (asar and zip readers, `SafeOutputTree`, `ArtifactPathRegistry`).
2. WS for `src/process` (environment passthrough, ownership).
3. WS for `src/browser` (the active Electron launcher).
4. A focused fuzz or timing test of the regexes in WS06-001.
