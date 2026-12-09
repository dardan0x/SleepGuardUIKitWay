# F16 — Sleep Apnea Signs

> Updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | Done (Debug only; needs the next shared release) |
| **Priority** | P1 |
| **Milestone** | M4 |
| **Blocked By** | — |
| **Started** | 2026-12-09 |
| **Completed** | 2026-12-09 |
| **Feature Doc** | [ADR 0017](../adr/0017-apnea-signs.md) |

## Summary

SleepGuard's Sleep Apnea Signs (its F29) in this app. While a night records, the app listens for pauses in breathing as well as snoring, and the night keeps what was heard. A report lists the signs together with Apple Watch data, and never scores them. Snoring Patterns becomes its Snoring segment. Debug builds only, until the owner decides. The rules, storage, text and screen content are shared; this app adds ports, use cases, a view model and navigation.

## Tasks

| ID | Task | Status | Depends On | Branch |
|----|------|--------|------------|--------|
| F16-T1 | Measure breathing while recording (Debug), Debug switch in Settings | Done | shared F29-T4 | `feature/f16/t1-measure-breathing` |
| F16-T2 | Apple Health read, report use case, sheet, Debug card | Done | shared F29-T5–T7 | `feature/f16/t2-apnea-signs-screen` |
| F16-T3 | Highlight per brand, snapshots, ADR 0017 | Done | shared F29-T6/T7 | `feature/f16/t2-apnea-signs-screen` |

Feature branch: `feature/f16-apnea-signs`. Task branches are merged into it locally; the owner merges it.

## Task Details

### F16-T1 — Measure breathing while recording

- `AudioCapturePort.start(rawAudioFileName:measuresBreathing:)`; `CaptureEngine` (shared) measures the 1–4 kHz breathing level per buffer.
- `RecordingSession.Settings.measuresBreathing`: every buffer's level goes to SleepCore's `BreathingPauseFinder`; its result is put on the draft at each checkpoint and at the stop, so a recovered night keeps it.
- `RecordingDraft.breathing` → `Night.breathing` → stored by SleepStore (`NightRecord.breathingData`).
- `RecordingFactory`: on only in Debug builds, when the shared `apneaSignsEnabled` preference is on. Settings shows the switch with the other debug rows.
- Tests: the night carries its breathing with the check on; nothing is measured with it off.
- Needs the shared release with F29-T4 (not tagged yet). With `TUIST_SHARED_LOCAL=1`: the in-app lane passes for all four brands, and SleepDomainTests (90) pass against the local shared. The standalone package lanes build against the pinned release, so they pass only after the bump.
- The Settings snapshots (all four brands) gained the Debug "Sleep Apnea Signs" row.

**Proposed highlights for F16-T3** (`Palette.highlight`): Nocturne `#5B4BFF`, Dawn `#3B6FD4` (a blue; owner, 2026-12-09: rust reads as a warning), Lite `#2B7FD9`.

### F16-T2 and T3 — The sheet, Apple Health and brand highlights

- `HealthAccessPort`: `requestBreathingAuthorization()`, `breathingData(from:to:)` over the shared `HealthKitBreathing`; `FakeHealthAccess` gained both.
- `LoadApneaSignsUseCase` (SleepDomain): nights with breathing in the window; with Apple Watch data on, Apple's data and stages for nights without them. 3 tests.
- `ApneaSignsViewModel` (on/off, part shown, Apple Watch, share; holds `SnoringPatternsViewModel`) and `ApneaSignsViewController` (shared `SleepApneaSignsContent`); `ApneaSignsExport` writes the shared PDF. 6 tests.
- `StatisticsRoutes.showApneaSigns`: set by `StatisticsFlow` only in Debug; the card replaces the Snoring Patterns card. The PDF goes to the share sheet.
- Brand highlights: Nocturne `#5B4BFF`, Dawn `#3B6FD4`, Lite `#2B7FD9`. The Settings snapshots of those three brands re-recorded (the Debug row's icon tile).
- Shared: `apneaSignsShowsSnoring` and `apneaSignsUsesAppleWatch` added to `SleepPreferences` (Shared `2f7d8fd`, not tagged). Until the owner tags it, the standalone Features and AppShell lanes fail on the pinned 0.40.0; against the local shared, Features (all suites), AppShell (86) and the in-app lane pass.
- Next: after the tag, `sh scripts/bump-shared.sh <version>`, run every lane, commit.
