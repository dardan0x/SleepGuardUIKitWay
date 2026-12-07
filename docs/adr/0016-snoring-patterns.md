# ADR 0016: Snoring Patterns is a brand value over shared rules

- **Status:** Accepted
- **Date:** 2026-12-07
- **Tasks:** F15-T1, F15-T2

## Context

SleepGuard has Snoring Patterns, an opt-in report on the last 30 days' recorded snoring. Its ADR 0012 sets the boundary: the report describes sounds, and gives no score, risk level or diagnosis. The owner wants the feature here too, in the SleepGuard brand only.

## Decision

- **The boundary holds here as well.** The rules (`SnoringPatterns`), text and layout are SleepGuardShared's, so this app can't say more than SleepGuard does.
- **`snoringPatterns: Bool` in `BrandConfiguration`** (ADR 0006): every brand links the audio code, so it is a value. SleepGuard says `true`, the others `false`: no card, no Settings row.
- **One use case follows the setting.** `MeasureSnoresUseCase` measures clips when the report is on and removes every measurement when it is off. The sheet and Settings store the setting and run it; a removal that failed is repeated at the next launch.
- **Measuring runs before the storage limits**, which delete clips, after a save and at launch.
- **The storage limits keep unnamed files while there is a checkpoint.** Measuring can take minutes, so a new night may be recording when they run, and the clip being written is in no checkpoint.

## Consequences

- Nothing is measured yet: `SnoringPatterns.includesRhythm` is `false` until the snore finder is checked on labelled clips.
- There is no remote switch. A released brand that says `true` shows the card, so its wording needs its review first.
- Leftover files from a crash stay until a run without a checkpoint.
- Settings reads the preferences on every appearance: it writes all of them back, and the sheet changes one.

## Alternatives

- **A port made by the brand**, as for Health: nothing here needs a framework only some brands link.
- **Sharing the measuring loop with SleepGuard:** its records live on the main context, ours never leave their actor. The abstraction would be larger than the loop.
