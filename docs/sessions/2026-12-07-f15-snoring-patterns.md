---
date: 2026-12-07
feature: F15
branch: feature/f15-snoring-patterns
title: Snoring Patterns in the SleepGuard brand
---

### Completed
- F15-T1: shared 0.38.0, the port, measurements in the repository, two use cases.
- F15-T2: the brand value, the sheet, the card on Statistics, the Settings row, ADR 0016.

### Technical Details
- Measuring runs before the storage limits, in a launch task the briefing doesn't wait for.
- The storage limits could delete the clip being written. They now keep unnamed files while there is a checkpoint.
- Settings read the preferences once and wrote all of them back, so it could undo a change made on another screen. It now reads them on every appearance.

### Files Changed
| File | What Changed |
|------|--------------|
| `Packages/Core` | Port, use cases, fakes, contracts, the storage-limit rule |
| `Packages/Adapters` | Conformance and store methods |
| `Packages/Features` | The sheet, the card, the Settings row; `StatisticsFeatureTests` |
| `Packages/AppShell`, `Apps/*/Sources/Brand.swift` | `snoringPatterns`, wiring, launch order |
| `Apps/HostedTests` | Registrations, the sheet's picture, SleepGuard's Settings picture |

### Architecture Decisions
- ADR 0016.

### Build Status
- Every lane passes, all four brands' in-app tests included. Layering, view size and strings checks pass.
- `sessionDetail.SleepGuard` failed in one run and passed in the next (render noise, reference unchanged).
- Not checked on a phone.

### Suggested Branch
`feature/f15/t2-screen`

### Suggested Commit
`F15-T2 — Snoring Patterns screen`

### Next Session
- Shared 0.38.1 (shorter bars for a little snoring), then re-record the sheet's picture.

### Open Questions
- Wording review before a release: this app has no remote switch.
