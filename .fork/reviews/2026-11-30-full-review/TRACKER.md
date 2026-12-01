# Full Repo Review — 2026-11-30

Repo: `z3r0fidev/rea_ghidra` @ `473d1ecbb` (fork of `morluto/rea` @ `0e07a3c87`)
Scope: entire local repo — ~10k tracked files; `src/` 5,232 files (~1.56M TS lines), `tests/` 3,283, `scripts/` 969, `bridge/` 50, `native/` 9, `website/` 110, `docs/` 213, plus CI/build config.
Mode: **static, read-only review.** No code changes, no `npm install`, no network beyond git. Findings go in per-agent reports in this folder.

Status legend: `[ ]` not started · `[~]` in progress · `[x]` done · `[!]` blocked

## Phase 0 — Planning
- [x] Orchestrator: partition the repo into review workstreams, assign specialist agents, write the dispatch plan below (see DISPATCH_PROMPTS.md)

## Phase 1 — Specialist reviews
- [x] WS01 `ghidra-provider-bridge` | senior-code-reviewer | P0 | ~297 files | src/ghidra/**; bridge/ghidra/** (Java); bridge/nativeaot/** (Java) ... | report: `01-ghidra-provider-bridge.md`
- [x] WS02 `process-exec-os-boundary` | security-auditor | P0 | ~311 files | src/process/**; src/main/**, src/main.ts; src/platform/**, src/signals/**, src/windows/** ... | report: `02-process-exec-os-boundary.md`
- [x] WS03 `archive-firmware-package-formats` | security-auditor | P0 | ~326 files | src/filesystem/**, src/compression/**; src/domain/{zip,iso9660,evtxArchive,compression,firmware,android,apkSignature}/**; src/firmware/**, src/uefi/**, src/deb/**, src/vsix/**, src/nuget/**, src/oci/** ... | report: `03-archive-firmware-package-formats.md`
- [x] WS04 `native-managed-binary-analysis` | senior-code-reviewer | P1 | ~876 files | src/native/**, src/domain/native/**, src/application/native/**; src/domain/{pe,apple,linux,windows,formatMetadata,managed,il2cpp,pcap,rust,python,evm,gpu,signals}/**; src/application/{managed,binary,binaryDiagnostics,wasm}/** ... | report: `04-native-managed-binary-analysis.md`
- [x] WS05 `browser-network-capture-electron` | security-auditor | P0 | ~264 files | src/browser/**, src/captures/**, src/inspector/**, src/electron/**, src/frida/**, src/sqlite/**; bridge/mitmproxy/** (Python); third_party/web-network-captures (pointers) ... | report: `05-browser-network-capture-electron.md`
- [x] WS06 `javascript-desktop-analysis` | senior-code-reviewer | P1 | ~844 files | src/javascript/**, src/domain/javascript/**, src/application/javascript/**; src/desktop/**, src/domain/desktop/**, src/application/desktop/**; third_party/wakaru (pointer) | report: `06-javascript-desktop-analysis.md`
- [x] WS07 `mcp-cli-config-surface` | security-auditor | P0 | ~806 files | src/server/**, src/cli/**, src/contracts/**, src/composition/**, src/ports/**, src/config/**, src/resources/**, src/model/**, src/reference/**; src/application/{environment,investigation,apiContract}/**, src/domain/apiContract/**; src/*.ts top-level files (cli*.ts, mcpDoctor*, doctorRuntime*, identity.ts, logger.ts, recorded*.ts, generatedPackageMetadata.ts, setupEnvironment.test.ts, homeDirectory.test.ts) ... | report: `07-mcp-cli-config-surface.md`
- [x] WS08 `core-domain-application-architecture` | system-architect | P1 | ~1900 files | src/domain/** EXCEPT subdirs owned by other workstreams (javascript, desktop, native, pe, apple, linux, windows, formatMetadata, managed, il2cpp, pcap, rust, python, evm, gpu, signals, process, zip, iso9660, evtxArchive, compression, firmware, android, apkSignature, apiContract); i.e. mainly src/domain/analysisView/** and remaining small dirs; src/application/** EXCEPT subdirs owned elsewhere (javascript, desktop, native, process, binary, binaryDiagnostics, managed, wasm, decompileDirectory, artifacts, environment, investigation, apiContract) ... | report: `08-core-domain-application-architecture.md`
- [x] WS09 `other-provider-adapters` | code-reviewer | P1 | ~163 files | src/hopper/**, src/hopperPaths/**, src/ida/**, src/kuna/**, src/jeb/**, src/java/**, src/cutter/**; bridge/hopper_bridge.py, bridge/test_hopper_bridge.py, bridge/ida/**, bridge/cutter/**; third_party/jadx-headless-mcp (pointer) | report: `09-other-provider-adapters.md`
- [x] WS10 `cicd-supply-chain-install` | security-auditor | P0 | ~169 files | .github/** (36 workflows, actions, codeql, dependabot, CODEOWNERS); .husky/**, .gitmodules, third_party/** (submodule pointers, READMEs), patches/**; package.json, package-lock.json, release-please-config.json, turbo.json, knip*.json, tsconfig*.json ... | report: `10-cicd-supply-chain-install.md`
- [x] WS11 `test-suite-health` | staff-engineer | P1 | ~3288 files | tests/** (acceptance, boundary, composition, conformance, evaluation, fixtures, process-global, support, ciTestSequencer.ts, processOwnershipRunner.ts); vitest*.ts, stryker*.mjs; also src/**/*.test.ts colocated tests as a sample | report: `11-test-suite-health.md`
- [x] WS12 `scripts-docs-website` | code-reviewer | P2 | ~1298 files | scripts/** EXCEPT files owned by WS01, WS02, WS07 and WS10 (mainly scripts/verify/**, scripts/lib/**, scripts/lint/**, scripts/fixtures/**, generate-*.mjs, record-*.mjs, run-*.mjs, verify-*.mjs, *.py website scripts); website/** (HTML, JS, locales, public, templates, evidence), docs/**, examples/**, assets/**, README.md, CONTRIBUTING.md, CHANGELOG.md, DISCLAIMER.md; scripts/website*.py, scripts/prepare-website.py, scripts/test-website*.py, scripts/audit-website-links.py | report: `12-scripts-docs-website.md`

## Phase 2 — Consolidation
- [x] Merge all findings, deduplicate, rank by severity → `SUMMARY.md`
- [x] Fork-specific notes (Ghidra focus, upstream-sync implications)

## Dispatch plan
| WS | Slug | Agent | Pri | ~Files | Key scope |
|---|---|---|---|---|---|
| 01 | ghidra-provider-bridge | senior-code-reviewer | P0 | 297 | src/ghidra/** |
| 02 | process-exec-os-boundary | security-auditor | P0 | 311 | src/process/** |
| 03 | archive-firmware-package-formats | security-auditor | P0 | 326 | src/filesystem/**, src/compression/** |
| 04 | native-managed-binary-analysis | senior-code-reviewer | P1 | 876 | src/native/**, src/domain/native/**, src/application/native/** |
| 05 | browser-network-capture-electron | security-auditor | P0 | 264 | src/browser/**, src/captures/**, src/inspector/**, src/electron/**, src/frida/**, src/sqlite/** |
| 06 | javascript-desktop-analysis | senior-code-reviewer | P1 | 844 | src/javascript/**, src/domain/javascript/**, src/application/javascript/** |
| 07 | mcp-cli-config-surface | security-auditor | P0 | 806 | src/server/**, src/cli/**, src/contracts/**, src/composition/**, src/ports/**, src/config/**, src/resources/**, src/model/**, src/reference/** |
| 08 | core-domain-application-architecture | system-architect | P1 | 1900 | src/domain/** EXCEPT subdirs owned by other workstreams (javascript, desktop, native, pe, apple, linux, windows, formatMetadata, managed, il2cpp, pcap, rust, python, evm, gpu, signals, process, zip, iso9660, evtxArchive, compression, firmware, android, apkSignature, apiContract) |
| 09 | other-provider-adapters | code-reviewer | P1 | 163 | src/hopper/**, src/hopperPaths/**, src/ida/**, src/kuna/**, src/jeb/**, src/java/**, src/cutter/** |
| 10 | cicd-supply-chain-install | security-auditor | P0 | 169 | .github/** (36 workflows, actions, codeql, dependabot, CODEOWNERS) |
| 11 | test-suite-health | staff-engineer | P1 | 3288 | tests/** (acceptance, boundary, composition, conformance, evaluation, fixtures, process-global, support, ciTestSequencer.ts, processOwnershipRunner.ts) |
| 12 | scripts-docs-website | code-reviewer | P2 | 1298 | scripts/** EXCEPT files owned by WS01, WS02, WS07 and WS10 (mainly scripts/verify/**, scripts/lib/**, scripts/lint/**, scripts/fixtures/**, generate-*.mjs, record-*.mjs, run-*.mjs, verify-*.mjs, *.py website scripts) |

Prompts: `DISPATCH_PROMPTS.md` (one `## WS<NN>-<slug>` section each). Order: wave 1 = P0 (01,02,03,05,07,10) in parallel, wave 2 = P1 (04,06,08,09,11), wave 3 = P2 (12). WS08 and WS11 counts overlap other workstreams; narrower workstream owns overlapping files. Blind spots: no execution (static only), sampling of ~1.5M LOC, submodule contents not checked out, Windows/macOS-only code paths.

## Log
- 2026-11-30 — Tracker created; orchestrator dispatched for planning.
- 2026-11-30 — Phase 0 complete: 12 workstreams defined, prompts written to DISPATCH_PROMPTS.md.
- 2026-11-30 — Wave 1 (P0: WS01, WS02, WS03, WS05, WS07, WS10) dispatched in parallel.
- 2026-11-30 — WS10 done: 0C/0H/2M/8L/4I.
- 2026-11-30 — WS07 done: 0C/1H/2M/6L/5I.
- 2026-11-30 — WS03 done: 0C/0H/1M/4L/4I.
- 2026-11-30 — Wave 2 started early: WS04, WS09 dispatched.
- 2026-11-30 — WS05 done: 0C/0H/3M/3L/4I. WS06 dispatched.
- 2026-11-30 — WS01 done: 0C/0H/4M/7L/5I. WS08 dispatched.
- 2026-11-30 — WS02 done: 0C/0H/1M/6L/4I. Wave 1 complete. WS11, WS12 dispatched (all 12 now dispatched).
- 2026-11-30 — WS04 done: 0C/0H/0M/2L/2I (low coverage: ~25 of 557 files deep-read).
- 2026-11-30 — WS09 done: 0C/0H/3M/7L/4I.
- 2026-11-30 — WS06 done: 0C/0H/1M/6L/3I.
- 2026-11-30 — WS12 done: 0C/0H/2M/6L/4I.
- 2026-11-30 — WS08 done: 0C/0H/3M/9L/2I.
- 2026-11-30 — WS11 done: 0C/0H/6M/6L/2I. Phase 1 complete; consolidation started.
- 2026-11-30 — Phase 2 complete: SUMMARY.md written (0C/1H/28M/71L/42I = 142; WS12-001 re-rated to Low; WS12 '27 ops' doubt refuted). Review complete.
