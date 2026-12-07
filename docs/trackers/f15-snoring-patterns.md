# F15 — Snoring Patterns

> Updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | Done (shared 0.38.1 and phone checks open) |
| **Priority** | P1 |
| **Milestone** | M4 |
| **Blocked By** | — |
| **Started** | 2026-12-07 |
| **Completed** | 2026-12-07 |
| **Feature Doc** | [f15-snoring-patterns.md](../features/f15-snoring-patterns.md) |

## Summary

SleepGuard's Snoring Patterns (its F28) in this app: an opt-in report on the last 30 days' recorded snoring. The rules, clip reading, storage, text and screen content are shared; this app adds ports, use cases, a view model and navigation. It describes sounds and gives no score or risk level.

## Tasks

| ID | Task | Status | Depends On | Branch |
|----|------|--------|------------|--------|
| F15-T1 | Shared 0.38.0, port, use cases, adapters | Done | shared 0.38.0 | `feature/f15/t1-domain-adapters` |
| F15-T2 | Brand value, sheet, card, Settings row, snapshots, ADR 0016 | Done | F15-T1 | `feature/f15/t2-screen` |

Feature branch: `feature/f15-snoring-patterns`. Task branches are merged into it locally; the owner merges it.

## Task Details

### F15-T1 — Port, use cases, adapters

- [x] `ClipSnoreSourcePort`, conformed by the shared `ClipSnores`
- [x] Measurements through `SessionRepositoryPort`; the fake and the SwiftData store pass the same contract
- [x] `MeasureSnoresUseCase` follows the setting: on measures, off removes
- [x] `LoadSnoringPatternsUseCase` gives SleepCore's report
- [x] Clips are measured before the storage limits, after a save and at launch
- [x] The storage limits keep files nothing names while there is a checkpoint: measuring first means a new night may be recording when they run, and the clip being written is in no checkpoint

### F15-T2 — Screen

- [x] `snoringPatterns` stated by all four brands; only SleepGuard has the card and the Settings row
- [x] The sheet, its view model and route; tests for both and for the flow
- [x] SleepGuard's pictures: the sheet (new) and Settings (one more row)
- [x] Checked on a simulator: on from the sheet, another setting changed, relaunch, off from Settings; Dawn has no card
- [ ] Shared 0.38.1 (shorter bars for a little snoring), then re-record the sheet's picture
- [ ] On a phone; wording review before a release

**Notes:** Settings read the preferences once and wrote all of them back, which would have undone Turn On. `sessionDetail.SleepGuard` failed once with differences of at most 3 of 255 levels and passed on the next run, with its reference unchanged.
