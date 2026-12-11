# F17 — Pause clips in Sleep Apnea Signs

> Updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | Done (Debug only; phone night open) |
| **Priority** | P1 |
| **Milestone** | M4 |
| **Blocked By** | — |
| **Started** | 2026-12-11 |
| **Completed** | 2026-12-11 |
| **Feature Doc** | [ADR 0017](../adr/0017-apnea-signs.md) (Pause clips) |

## Summary

SleepGuard's pause clips (its F30) in this app. While a night records with the check on, each confirmed pause in breathing is saved as a short clip (about 8 s before to 5 s after, at most 10 per night) from its own audio, never the snoring clip's. When the night is saved, it keeps its 5 longest only if it reached the sign level. Clips go when the report finds no signs, when they leave the 30-day window, and when the check is turned off. The sheet lists the 6 newest under the report, to listen to. The rules, audio and content are SleepGuardShared 0.45.0; this app adds the port method, the use cases and the view model.

## Tasks

| ID | Task | Status | Depends On | Branch |
|----|------|--------|------------|--------|
| F17-T1 | Shared 0.45.0; save, keep, delete and list pause clips; sheet playback; parity test | Done | shared F30-T2–T5 | `feature/f17/t1-domain` |

Feature branch: `feature/f17-pause-clips`, merged into `feature/f16-apnea-signs`, so the owner merges only the apnea branch.

## Task Details

### F17-T1

- **Port:** `AudioCapturePort.savePauseClip(from:to:id:)`. The shared `CaptureEngine` already has it (its ring of recent audio exists only while breathing is measured).
- **Recording:** `RecordingSession` asks for a clip once the breathing after a pause is recorded; `PauseClips.adding` keeps the 10 longest. The draft carries them on `breathing.clips` at each checkpoint and at the stop; `stop` waits for the saves.
- **Saving:** `CommitSessionUseCase` keeps `PauseClips.kept` (a recovered night too). A clip left out is a file no night names, which the storage sweep removes.
- **Deleting:** `DeleteSession(s)UseCase` and `DiscardRecordingUseCase` take pause clips; storage limits count them (`NightFiles.pauseClipFileNames`) and `removeClips` forgets them. `SessionRepositoryPort.removePauseClips(named:)`.
- **Later:** `PrunePauseClipsUseCase` (launch, turning the check off in the sheet or Settings): every clip with the check off, every clip on "no signs", nights before the window.
- **Sheet:** `LoadApneaSignsUseCase.pauseClips()` (6 newest, newest night first); `ApneaSignsViewModel` plays one at a time through `ClipPlayerPort` and stops when the sheet goes.
- **Debug sample nights:** the 3 newest at the sign level get clips with sample audio.
- **Tests:** `PauseClipTests` (recording, keep/none, prune ×3, delete/discard, the list; parity: snoring events and clip calls are the same with the check off and on), contract checks for `removePauseClips`, view model tests (playback, turn off deletes), the Settings toggle.

## Open

- One real night on a phone with the check on.
