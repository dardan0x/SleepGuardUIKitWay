---
date: 2026-12-06
feature: F13
branch: feature/f13/t26-brand-health-port
title: The brand's composition makes the Health port
---

### Completed
- F13-T26: `health` moved from `BrandConfiguration` to `BrandComposition.makeHealthAccess()`. The configuration is only plain values.

### Technical Details
- The container's `healthAccess` is `.cached`: it owns the instance the configuration used to hold.
- Brand targets declare and import `SleepDomain` to name `HealthAccessPort`.

### Files Changed
| File | What Changed |
|------|--------------|
| `Packages/AppShell/Sources/AppShell/Brand/BrandComposition.swift` | The new requirement; `health` removed from the configuration |
| `Packages/AppShell/Sources/AppShell/Container+AppShell.swift` | `healthAccess` calls the brand, cached |
| `Packages/AppShell/Sources/AppShellTestSupport/TestBrand.swift` | Holds the test's Health port |
| `Apps/*/Sources/Brand.swift` | Each brand implements `makeHealthAccess()` |
| `Apps/HostedTests/ScreenSnapshots.swift` | Asks the brand whether it has Health |
| `Tuist/ProjectDescriptionHelpers/Target+Brand.swift` | Brand targets link `SleepDomain` |
| AGENTS, CLAUDE, README, `docs/` | The new contract; ADR 0006 amended; `brands.md` brought up to date (Dawn, the current values) |

### Architecture Decisions
- **No default implementation** (ADR 0006): returning the adapter would link HealthKit in every brand; returning `nil` would let a brand forget Health.

### Build Status
- `run-tests.sh`: all lanes pass, every brand's in-app tests included. Layering, view size and strings checks pass.
- `swiftformat --lint` flags `TestBrand.swift` and `SnoreInterrupter.swift`, both already flagged before this change.
- Not verified: Apple Health on a device.

### Suggested Branch
`feature/f13/t26-brand-health-port`

### Suggested Commit
`F13-T26 — Brand composition makes the Health port`

### Next Session
- F9-T4: UI polish, then the brands' screenshots.

### Open Questions
- `Target+Brand.swift` links `SleepPersistenceAdapter` for a `BrandConfiguration.preferences` that doesn't exist. Remove it?
- F13-T25 (pinned shared release) is in git but not in the trackers.
