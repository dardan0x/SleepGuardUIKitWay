# F15 — Snoring Patterns

> Updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | In Progress |
| **Priority** | P1 |
| **Milestone** | M4 |
| **Blocked By** | — |
| **Started** | 2026-12-07 |
| **Completed** | — |
| **Feature Doc** | — |

## Summary

SleepGuard's Snoring Patterns (its F28) in this app: an opt-in report on the last 30 days' recorded snoring. The rules, clip reading, storage, text and screen content are shared; this app adds ports, use cases, a view model and navigation. It describes sounds and gives no score or risk level.

## Tasks

| ID | Task | Status | Depends On | Branch |
|----|------|--------|------------|--------|
| F15-T1 | Shared 0.38.0, port, use cases, adapters | Done | shared 0.38.0 | `feature/f15/t1-domain-adapters` |
| F15-T2 | Brand value, sheet, card, Settings row, snapshots, ADR 0016 | Backlog | F15-T1 | `feature/f15/t2-screen` |

Feature branch: `feature/f15-snoring-patterns`. Task branches are merged into it locally; the owner merges it.

## Task Details

### F15-T1 — Port, use cases, adapters

- [x] `ClipSnoreSourcePort`, conformed by the shared `ClipSnores`
- [x] Measurements through `SessionRepositoryPort`; the fake and the SwiftData store pass the same contract
- [x] `MeasureSnoresUseCase` follows the setting: on measures, off removes
- [x] `LoadSnoringPatternsUseCase` gives SleepCore's report
- [x] Clips are measured before the storage limits, after a save and at launch
- [x] The storage limits keep files nothing names while there is a checkpoint: measuring first means a new night may be recording when they run, and the clip being written is in no checkpoint
