# WS04 native-managed-binary-analysis review

## Summary
Scope: native, managed and other binary-format analysis (557 non-test, non-fixture `.ts` files enumerated across the WS04 directories). I deep-read about 25 boundary files: ELF compressed-section and Mach-O fixup/segment handling, IL2CPP metadata header and table admission, Rust auditable-section inflate, PE/Image4 DER depth handling, the YARA include scanner and the Wabt/EVM/pcap/Flutter/GPU file-read and spawn sites. The rest was covered by risk greps (see Coverage notes).

Overall risk posture is low. Every untrusted-size allocation I examined is admitted against a file size or a named budget before allocation. All three zlib decode sites set `maxOutputLength`. DER and ASN.1 depth is capped. BigInt-to-Number conversions are guarded by safe-integer or file-range checks. External tools run from private snapshots with absolute paths. The domain layer has no engine, process or provider imports, and the application layer imports no concrete format provider.

I found no Critical, High or Medium issues. The findings are small consistency and defence-in-depth points:
1. Zlib decoding runs synchronously on the event loop (WS04-001).
2. The EVM host re-decodes the carrier after the worker has already done so (WS04-002).
3. tshark takes the capture path without a `--` terminator (WS04-003).
4. A lipo regex uses unanchored `[\s\S]*` (WS04-004).

Counts: Critical 0, High 0, Medium 0, Low 2, Info 2. Nothing was executed (static review only), so no finding here is runtime-confirmed.

## Findings
| ID | Severity | file:line | Issue | Evidence | Recommendation |
|---|---|---|---|---|---|
| WS04-001 | Low | `src/domain/native/elfCompressedSection.ts:234-240,327-337`; `src/labview/LabviewRsrc.ts:179`; `src/rust/RustAuditableReader.ts:210` | Zlib inflation is synchronous (`inflateSync`) and cannot observe cancellation. The zstd and GPU paths are cooperative or async. | `decodeElfCompressedSectionCooperative` returns `inflateDeclared(...)` straight away for non-zstd (line 234), and `inflateDeclared` calls `inflateSync(payload, { info: true, maxOutputLength })` (line 337). Zstd goes through `decodeZstandardFramesCooperative` with a `pause` callback. `GpuPayloadCodec.ts:117` uses async `unzip(bytes, { maxOutputLength, info: true })`. The ELF DWARF default decompression budget is 256 MiB (`src/domain/native/dwarfUnits.ts:273-276`). | Use async `zlib.inflate` or `unzip` with `maxOutputLength`, as `GpuPayloadCodec` and `KernelBuildConfig.ts:230` already do. Then the "cooperative" ELF entry point is cooperative for both codecs, and a hostile `.zdebug_*` or `SHF_COMPRESSED` section cannot stall the MCP server for the duration of a large inflate. Memory is already bounded, so this is responsiveness and cancellation only. Confidence: medium on practical impact, since I did not measure inflate time. |
| WS04-002 | Low | `src/evm/EvmoleInterfaceProvider.ts:789-806`; `src/evm/EvmBytecodeCarrier.ts:3-33`; `src/evm/EvmoleInterfaceWorker.ts:30,49-52` | Carrier decoding is performed twice, once in the resource-limited worker and again in the host after a successful reply. AGENTS.md asks consumers to use the owner's parsed facts rather than reinterpret raw source. | The host calls `decodeEvmBytecodeCarrier(carrier.bytes, input.encoding)`, then compares sha256, hex and length against `reply.bytecode`. The host copy runs under no worker `prlimit`. `decodeEvmBytecodeCarrier` makes several full copies (UTF-8 string, slice/replace, `Buffer.from(code,"hex")`, `Uint8Array.from`), then `Buffer.from(selectedBytes).toString("hex")` makes another. The host read is bounded by the same `input_bytes` admission, so this is a memory-amplification and duplicated-decision concern, not an unbounded one. | If the cross-check is a deliberate integrity guard against a lying worker, say so in a comment. Otherwise trust the worker's `bytecode.sha256` and `bytes`, and hash the carrier in the host only for the carrier identity. At minimum, avoid the redundant `Uint8Array.from(Buffer.from(...))` copy in the carrier decoder. |
| WS04-003 | Info | `src/pcap/PcapProvider.ts:1218-1227,1256-1270` vs `:1162` | The tshark argv passes `-r snapshot.path` with no `--`. The capinfos call uses `--`. | The capinfos call is `["-M","-S","--",snapshot.path]`. The tshark calls are `["-n","-r",snapshot.path,"-T","json",...]`. The path is an absolute private snapshot path, so it is the `-r` option argument and cannot parse as an option. | None needed today. Optionally add a one-line comment saying the path is the `-r` argument and absolute, so a later refactor does not move it to a positional position. |
| WS04-004 | Info | `src/domain/apple/lipo.ts:80-83` | The thin-file regex uses an unanchored `[\s\S]*` between two literals on tool output. | `/(?:^\|\r?\n)Non-fat file:[\s\S]* is architecture: ([^\r\n]+)$/u` is applied to `output.trimEnd()`. Backtracking is polynomial only if the echoed path contains many `Non-fat file:` or ` is architecture: ` repeats. The echoed value is a filesystem path (at most about 4 KiB) inside a 64 MiB output cap (`nativeCommandOutput.ts:2`), so the practical cost is negligible. | No action required. If this parser is ever fed longer text, replace the regex with an indexOf/lastIndexOf scan for the final ` is architecture: ` field. This is also a text-scraping parser of a tool's output, which AGENTS.md accepts only when no structured format exists. |

## Positive observations
- Decompression is consistently bounded by the declared size. `elfCompressedSection.ts:156,327`, `LabviewRsrc.ts:171-181` (charges both compressed input and declared output against a shared budget before inflating), `RustAuditableReader.ts:200-215` (ratio, stored-extent and trailing-bytes checks, PE alignment) and `GpuPayloadCodec.ts:58,117` all set `maxOutputLength`.
- Declared sizes are admitted before allocation:
  - `NativePlistSource.ts:490-504` checks the size against `MAX_NATIVE_PLIST_BYTES`, reads in a loop, re-stats, and fails on identity change.
  - `FlutterBuildProvider.ts:1285-1310` checks the library size while streaming, then allocates exactly the budgeted size plus one byte.
  - `flutter/ElfBuildId.ts:44-57` and `gpu/GpuSource.ts:105-130` check ranges with `Number.isSafeInteger` and a remaining-budget counter before `Buffer.alloc(size)`.
- Mach-O segment and section handling is careful about 64-bit values. `appleMachoSelection.ts:257-299` checks `fileOffset + fileSize` against the slice in BigInt before converting, and rejects section sizes above `MAX_SAFE_INTEGER`. `DartElf.ts:95-125,215-235` and `domain/native/elfImage.ts:23-72` do the same for ELF.
- Chained-fixup walking (`appleMachoFixups.ts:355-395`) is strictly forward-progress and bounded by the file-backed page. The location bitmap is sized at one eighth of the page, which the source comment states.
- IL2CPP metadata (`Il2cppMetadataFile.ts:886-972`) validates header sections, record sizes and counts up front (`checkSections`, `checkedSectionCount`, `recordCounts`). It decodes through a generator with `yield`, so it can be made cooperative, and it sizes link-fact arrays only from admitted counts.
- DER and ASN.1 recursion has explicit depth caps with named, documented limits: `image4.ts:22,232-236,514-525` and `PeCertificateAsn1.ts:61-85`.
- Layering is clean. No `src/domain/**` file in scope imports `node:fs`, `node:child_process`, `process/`, `providers/` or `application/`. The only apparent hit, `signals/signalRecording.ts:2`, imports `domain/process/processArgument.js`. No `src/application/**` file imports a concrete format provider (native, il2cpp, dotnet, wasm, evm, pcap, rust, go, python, erlang, labview, v8, flutter, gpu, yara).
- External-tool invocation goes through supervised owners (`runOwned`, `ProviderProcessSupervisor`, `snapshotEnvironment`, `PrivateRuntimeRoot`). The only raw-looking spawn site in scope is `NativeUiHelperRuntime.ts:64,101`, which uses the shared `execFileOutput`. Wabt tools run against a private `module.wasm` copy with a fixed argv (`WabtArtifactProvider.ts:311-318`). tshark uses `--temp-dir` under a private configuration path (`PcapProvider.ts:1224`). The YARA rule-include scanner (`YaraRuleIncludes.ts`) models libyara's lexer states and documents that it can only over-report directives.
- Hex-carrier trimming deliberately avoids a backtracking regex (`EvmBytecodeCarrier.ts:19-23`), and the final pair check is linear.

## Coverage notes
- Examined in depth (entry points and bounds helpers):
  - `src/domain/native/elfCompressedSection.ts`
  - `src/domain/native/elfImage.ts`
  - `src/domain/native/peImage.ts`
  - `src/domain/apple/appleMachoSelection.ts`
  - `src/domain/apple/appleMachoFixups.ts` (chain walk and rebase bitmap)
  - `src/domain/apple/appleArchiveFormat.ts` (XML probe loop)
  - `src/domain/apple/lipo.ts` (regex)
  - `src/il2cpp/Il2cppMetadataFile.ts` (header and table admission)
  - `src/rust/RustAuditableReader.ts` (inflate)
  - `src/labview/LabviewRsrc.ts` (inflate)
  - `src/gpu/GpuPayloadCodec.ts`
  - `src/gpu/GpuSource.ts`
  - `src/flutter/DartElf.ts`
  - `src/flutter/ElfBuildId.ts`
  - `src/flutter/FlutterBuildProvider.ts` (streaming and allocation)
  - `src/native/NativePlistSource.ts`
  - `src/native/LldbRetainedObservations.ts`
  - `src/native/LldbCallTracer.ts` (read-back sites)
  - `src/evm/EvmBytecodeCarrier.ts`
  - `src/evm/EvmoleInterfaceWorker.ts`
  - `src/evm/EvmoleInterfaceProvider.ts` (reply handling)
  - `src/pcap/PcapProvider.ts` (argv)
  - `src/pcap/PcapConfiguration.ts` and `src/pcap/PcapNativeBound.ts` (regex construction)
  - `src/wasm/WabtArtifactProvider.ts` (argv)
  - `src/yara/YaraRuleIncludes.ts` (header and structure only)
- Skimmed through greps only. I ran these over the 557-file scope list (excluding tests and fixtures) and examined only a subset of hits:
  - allocation (`Buffer.alloc`, `new Uint8Array`, `Array.from({length})`)
  - `while (true)` and `for (;;)`
  - `Number(...)` on offsets and sizes
  - decompression calls
  - `JSON.parse` and `new RegExp`
  - `child_process` and `execFile` imports
  - layering imports
- Not examined (follow-up reviews suggested):
  - **Parsers.** `src/native/elf/ElfUnwindTables.ts` (2303 lines), `ElfDependencyParser.ts`, `ElfNoteParser.ts`, `KernelModuleParser.ts`, `src/native/dwarf/*`, `src/native/pe/*` (resources, certificate parsing beyond the depth cap) and `nativeAotPe.ts` (1991 lines, custom inflate with capacity doubling at lines 458 and 1011).
  - **Managed code.** `src/dotnet/*`, including `ManagedMemberRows.ts`.
  - **Python.** `src/python/PythonPycParser.ts`.
  - **Other formats.** `src/erlang/BeamParser.ts`, `src/go/*`, and V8 (`src/v8`). `src/v8` was not found in the scoped file list.
  - **Linux log and filesystem parsers.** `src/domain/linux/systemdJournal.ts`, `auditdLog.ts` and `utmp.ts`, plus `src/domain/windows/ntfsMft.ts` (1163 lines, fixup and record loops).
  - **Pcap.** `src/pcap/PcapOutput.ts` and `tsharkJsonPackets.ts`.
  - **Apple.** Most of the remaining `src/domain/apple/*`: `dylibResolution`, `propertyListDecodeBudget`, `jvmClassFile`.
  - **YARA.** The detailed logic of `YaraMatchesProvider.ts` (1269 lines).
  - **Tooling.** `src/native/pwntools/*` and `LldbCallTracer.ts` outside the read-back paths.
  - **`third_party/*`.** `third_party/wabt` and `third_party/evmole` are pointers only. Vendored upstream code was not reviewed.
- Limitations: static reading only, and no `node_modules`. Budget values and defaults are taken from source, not from running tests. The EVM worker's actual `prlimit` application, and tshark/Wabt behaviour on hostile inputs, are not verified (the dissector or parser itself is the remaining untrusted-input attack surface for those external tools, mitigated by the resource limits noted above).
- Recent churn is concentrated in `NativeMacOSProvider.ts`, `NativeMachoInspection.ts`, `AppleDispatchMetadata.ts`, `ElfNoteParser.ts`, `EvmoleInterfaceProvider.ts` and `WabtArtifactProvider.ts` (60-day `git log` counts). The first three are Mach-O/Apple files and were not deep-read, so they are the highest-value next targets.
