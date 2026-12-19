# Upstream issue drafts (morluto/rea)

Drafts from the 2026-11-30 full review (`.fork/reviews/2026-11-30-full-review/SUMMARY.md`), top 5 items.
Source revision for all drafts: upstream `0e07a3c87`. Public items (#1, #2, #5) have **not** been filed. Filing needs explicit approval.

Each item is routed by upstream's `SECURITY.md`:

- Boundary violations, including a bypass of a documented resource or cancellation control, or cross-user effects, go to **private reporting** (Security tab → "Report a vulnerability").
- Hangs, resource use and design limits go to **public issues**, using `.github/ISSUE_TEMPLATE/`.

| #   | File                                      | Route                           | Template          | Review IDs                                                   |
| --- | ----------------------------------------- | ------------------------------- | ----------------- | ------------------------------------------------------------ |
| 1   | `01-bug-bounded-read-bytes.md`            | Public issue                    | Bug report        | WS01-001, WS09-001, WS07-006                                 |
| 2   | `02-design-http-mcp-optional-auth.md`     | Public issue                    | Design discussion | WS07-001, WS07-002                                           |
| 3   | private draft (gitignored)                | **Private advisory: submitted** | Security tab      | WS06-001                                                     |
| 4   | private draft (gitignored)                | **Private advisory: submitted** | Security tab      | WS07-003                                                     |
| 5   | `05-bug-bridge-preauth-bounds.md`         | Public issue                    | Bug report        | WS09-002, WS09-008, WS01 (accept loop)                       |
| 6   | `06-bug-nativeaot-producer-stub-drift.md` | Public issue                    | Bug report        | 2026-12-19 offline test run (not from the 2026-11-30 review) |

How the routing was decided:

- **#2:** `SECURITY.md` documents that HTTP MCP has no client authentication and that the session ID is not a boundary. So this is a design request, not a vulnerability.
- **#3, #4:** in scope of SECURITY.md private reporting. Details are kept only in the local, gitignored drafts and the private advisories.

## Submitted

- 2026-12-01: #3 and #4 submitted via private vulnerability reporting (GHSA-5j88-f3vf-23hr, GHSA-75rc-333j-6mqq), state: triage.
- 2026-12-02: #1 posted as a comment on existing issue morluto/rea#15316 (already fixed on the TS side by #15583; comment asks for bridge-side limits): https://github.com/morluto/rea/issues/15316#issuecomment-7363391229
- 2026-12-02: #2 filed as morluto/rea#16160 (design: optional HTTP MCP authentication).
- 2026-12-02: #5 filed as morluto/rea#16161 (bug: bridge pre-auth bounds).

## Not yet filed

- 2026-12-19: #6 drafted against upstream `5f08fc1f95` (NativeAOT producer test fixture stubs predate #13548). The suggested fix was verified locally (test passes 1/1). Test-fixture bug, so a public issue. Filing needs explicit approval.
