---
date: 2026-12-11
feature: F17
branch: feature/f17-pause-clips
title: Pause clips in Sleep Apnea Signs (Debug)
---

### Completed
- F17-T1: Shared 0.45.0. Pause clips are saved while recording, kept only from nights at the sign level (5 longest), deleted on "no signs", outside the window or with the check off, and listed and played in the sheet.

### Technical Details
- Clips come from the shared `CaptureEngine.savePauseClip` (its own ring of audio); the snoring clip, detection and the Snore Interrupter are untouched. A parity test checks the snoring is the same with the check off and on.
- Which clips stay is SleepCore's `PauseClips`, applied in `CommitSessionUseCase` (recovered nights too) and `PrunePauseClipsUseCase` (launch, turn off).
- The sheet shows the 6 newest; one plays at a time through `ClipPlayerPort`.

### Files Changed
| File | What Changed |
|------|--------------|
| `Packages/*/Package.swift`, `Package.resolved`, `Project.swift` | Shared 0.45.0 |
| `Packages/Core/Sources/SleepDomain/Ports/AudioCapturePort.swift` | `savePauseClip` |
| `Packages/Core/Sources/SleepDomain/Ports/SessionRepositoryPort.swift` | `removePauseClips(named:)`; docs |
| `Packages/Core/Sources/SleepDomain/Recording/RecordingSession.swift` | Saves pause clips, puts them on the draft |
| `Packages/Core/Sources/SleepDomain/UseCases/CommitSessionUseCase.swift` | Keeps `PauseClips.kept` |
| `Packages/Core/Sources/SleepDomain/UseCases/DeleteSessionUseCase.swift`, `DiscardRecordingUseCase.swift` | Pause clips deleted with the night |
| `Packages/Core/Sources/SleepDomain/UseCases/EnforceStorageLimitsUseCase.swift` | Forgets pause clips too |
| `Packages/Core/Sources/SleepDomain/UseCases/LoadApneaSignsUseCase.swift` | `pauseClips()`, `NightPauseClip` |
| `Packages/Core/Sources/SleepDomain/UseCases/PrunePauseClipsUseCase.swift` | new |
| `Packages/Core/Sources/SleepDomainTestSupport/*` | Fakes, contract checks |
| `Packages/Adapters/Sources/SleepPersistenceAdapter/Store/SwiftDataSessionStoreAdapter.swift` | Pause clips in `nightFiles`, `removeClips`, `removePauseClips` |
| `Packages/Features/Sources/StatisticsFeature/ApneaSignsViewModel.swift`, `ApneaSignsViewController.swift` | Clip rows, playback, turn off deletes |
| `Packages/Features/Sources/SettingsFeature/*` | Turning the check off deletes the clips |
| `Packages/AppShell/Sources/AppShell/*` | Factory, launch prune, sheet and Settings wiring, sample pause clips (Debug) |
| Tests | `PauseClipTests` (10), view model (2), Settings (1), `UseCaseTests` stub |
| `docs/adr/0017-apnea-signs.md`, trackers | Amendment, F17 |

### Architecture Decisions
- No new ADR: the ADR 0017 amendment records it, following SleepGuard's ADR 0013.

### Build Status
- See the merge commit; all lanes run with `sh scripts/run-tests.sh`.

### Suggested Branch
`feature/f17/t1-domain` → `feature/f17-pause-clips` → `feature/f16-apnea-signs`

### Suggested Commit
`F17-T1 — Pause clips in Sleep Apnea Signs`

### Next Session
- One real night on a phone with the check on.

### Open Questions
- Does the playback filter dull breathing? (Also open in SleepGuard.)
