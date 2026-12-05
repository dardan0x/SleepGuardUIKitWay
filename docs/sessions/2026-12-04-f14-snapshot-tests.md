---
date: 2026-12-04
feature: F14
branch: feature/f14/t1-snapshot-tests
title: Screen snapshot tests per brand
---

### Completed
- F14-T1: swift-snapshot-testing 1.19.7 in the hosted tests. Five screens (History empty and loaded, Session Detail, Last 7 Nights, Settings) per brand, from their factories over fakes and the seeded sample nights at a fixed date, UTC (ADR 0015).

### Technical Details
- `ScreenSnapshots.container()`: the running brand over fakes (repository, files, stages, preferences, Health not granted, device services with no permissions).
- The view model loads first; `ScreenSnapshots.until` waits through Observation.
- One long-lived 390×844 dark window. A 1.5 s sleep lets the appear animations settle, then the test draws the window with `drawHierarchy` and compares the `UIImage` (`perceptualPrecision: 0.98`).
- Three dead ends, kept in the feature doc: `.image(on:)` draws before `onAppear` and drops glass controls; `.wait` blocks the main thread so the animation stops; `drawHierarchyInKeyWindow` re-parents the window and crashed UIKit's deferred `viewDidDisappear`.
- CI destination pinned to `OS=26.2`.

### Verification
- Every brand: recorded, then passed 2–3 times in a row with no restarts.
- A changed Nocturne card colour failed 4 of Nocturne's 5 pictures (History-empty has no card), and the brand file was restored.
- `run-tests.sh`: macOS, Core, Adapters, Presentation and Features pass; all four `HostedTests` pass (18 tests each).
- AppShell standalone fails on the uncommitted preferences-store work (`TestBrand.swift`: extra argument `preferences`), not on this change.
- Layering, view size, strings and SwiftFormat checks pass.
- Not verified: CI on the runner's iOS 26.2.

### Files Changed
| File | What Changed |
|------|--------------|
| `Project.swift` | swift-snapshot-testing package |
| `Tuist/ProjectDescriptionHelpers/Target+Brand.swift` | Hosted tests depend on `SleepDomainTestSupport` and `SnapshotTesting` |
| `Apps/HostedTests/ScreenSnapshots.swift` | Container of fakes, the snapshot window, the comparison, the Observation wait |
| `Apps/HostedTests/ScreenSnapshotTests.swift` | Five screen tests |
| `Apps/HostedTests/__Snapshots__/ScreenSnapshotTests/*.png` | 20 reference pictures |
| `.github/workflows/ci.yml` | Simulator OS pinned to 26.2 |
| `docs/adr/0015-snapshot-tests.md` | New ADR |
| `AGENTS.md`, `CLAUDE.md` | Testing rule: screens are snapshot-tested per brand |
| `docs/architecture/testing.md` | How to add and re-record a snapshot |
| `docs/trackers/f14-snapshot-tests.md`, `docs/features/f14-snapshot-tests.md`, `docs/FeatureTracker.md`, `docs/Roadmap.md` | F14 |
