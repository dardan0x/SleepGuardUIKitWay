---
date: 2026-12-09
feature: F16
branch: feature/f16-apnea-signs
title: Sleep apnea signs - sheet, Apple Health, brand highlights (Debug)
---

### Completed
- F16-T2: Apple Health breathing read, `LoadApneaSignsUseCase`, `ApneaSignsViewModel` and controller over the shared sheet, Debug card on Statistics, PDF to the share sheet.
- F16-T3: highlight per brand (Nocturne `#5B4BFF`, Dawn `#3B6FD4`, Lite `#2B7FD9`), snapshots, ADR 0017.

### Technical Details
- The card's route is set only under `#if DEBUG` in `StatisticsFlow`, in every brand; Release keeps Snoring Patterns.
- Snoring Patterns' view model is held unchanged as the sheet's second part.
- Two preferences added in Shared (`apneaSignsShowsSnoring`, `apneaSignsUsesAppleWatch`), Shared `2f7d8fd`, not tagged.

### Files Changed
| File | What Changed |
|------|--------------|
| `Packages/Core/Sources/SleepDomain/Ports/HealthAccessPort.swift` | Breathing permission and read |
| `Packages/Core/Sources/SleepDomain/UseCases/LoadApneaSignsUseCase.swift` | new |
| `Packages/Core/Sources/SleepDomainTestSupport/FakeSettingsPorts.swift` | Fake Health breathing |
| `Packages/Adapters/Sources/SleepHealthAdapter/HealthKitAccessAdapter.swift` | Over `HealthKitBreathing` |
| `Packages/Features/Sources/StatisticsFeature/ApneaSigns*.swift` | new: view model, controller, PDF export |
| `Packages/Features/Sources/StatisticsFeature/Statistics*.swift`, `SnoringPatternsViewController.swift` | Route, card, shared state mapping |
| `Packages/AppShell/Sources/AppShell/Statistics/*`, `Container+AppShell.swift` | Sheet, share, factory |
| `Apps/*/Sources/Brand.swift` | Highlights |
| `Apps/HostedTests/*` | Registration list; 3 Settings snapshots |
| Tests | `ApneaSignsUseCaseTests` (3), `ApneaSignsViewModelTests` (6) |
| `docs/adr/0017-apnea-signs.md`, tracker | Decision, status |

### Architecture Decisions
- ADR 0017: Debug only in every brand, no brand value.

### Build Status
- Against local Shared: Core (93), Features, AppShell (86), in-app lane for all four brands pass; layering, view-size, hardcoded-strings pass.
- Standalone Features/AppShell lanes fail on the pinned 0.40.0 until the next shared tag.

### Suggested Branch
`feature/f16/t2-apnea-signs-screen`

### Suggested Commit
`F16-T2/T3 — Sleep Apnea Signs sheet, Apple Health and brand highlights (Debug)`

### Changes done
- Merged into `feature/f16-apnea-signs` and pushed.

### Next Session
- After the owner tags Shared: `sh scripts/bump-shared.sh <version>`, all lanes, commit; same bump in SleepGuard.

### Open Questions
- In Debug, brands without Snoring Patterns show it inside this sheet (ADR 0017). Fine for trying, or hide the Snoring part there?
