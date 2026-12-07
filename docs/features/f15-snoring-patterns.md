# F15 — Snoring Patterns

An opt-in report on what the last 30 days' nights have in common. It describes sounds and gives no score or risk level (ADR 0016). SleepGuard brand only.

## Files

| File | Purpose |
|------|---------|
| `Packages/Core/Sources/SleepDomain/Ports/ClipSnoreSourcePort.swift` | Reads the snores in a clip |
| `…/UseCases/MeasureSnoresUseCase.swift` | Measures clips when on, removes measurements when off |
| `…/UseCases/LoadSnoringPatternsUseCase.swift` | The report |
| `Packages/Features/Sources/StatisticsFeature/SnoringPatterns*.swift` | The sheet |
| `Packages/AppShell/Sources/AppShell/Statistics/` | Presents and builds it |

The rules, clip reading, storage, text and layout are SleepGuardShared's.

## Navigation

`StatisticsRoutes.showSnoringPatterns` (`nil`: no card) → `StatisticsFlow` presents the sheet.

## State

| State | Where |
|-------|-------|
| `snoringPatterns` | `BrandConfiguration` |
| `snoringPatternsEnabled`, off by default | `AppPreferences` |
| Clip measurements | The event record |
| The report | Not stored |

## Edge cases

- Fewer than 5 nights with 4 recorded hours: says how many are missing.
- Turned off while clips are measured: nothing from that run is kept.
- Closing the sheet doesn't stop a change or the measuring.

## Tasks

F15-T1, F15-T2.
