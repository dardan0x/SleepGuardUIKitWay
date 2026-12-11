# ADR 0017: Sleep Apnea Signs is Debug only, in every brand, over shared rules

- **Status:** Accepted
- **Date:** 2026-12-09
- **Tasks:** F16-T1, F16-T2, F16-T3

## Context

SleepGuard's F29 listens for pauses in breathing while recording and lists signs of sleep apnea from the last 30 days, with Apple Watch data (its ADR 0013). Telling someone they show signs of sleep apnea is very likely a medical device claim, so the feature isn't released. The owner wants it here too, so both apps can be tried on the same nights.

## Decision

- **The boundary holds here as well.** The rules (`ApneaSigns`), text, sheet and PDF are SleepGuardShared's. Signs are listed, never scored.
- **Debug builds only, no brand value.** `StatisticsFlow` sets the card's route only under `#if DEBUG`; Release builds keep the Snoring Patterns card where the brand has it. A brand value would make releasing it one line in a brand's file. It needs a decision, regulatory advice and new wording first.
- **Every brand shows it in Debug.** Each brand has its own highlight colour for the card (`Palette.highlight`: Nocturne `#5B4BFF`, Dawn `#3B6FD4`, Lite `#2B7FD9`; SleepGuard keeps the default).
- **Apple Health through `HealthAccessPort`.** `requestBreathingAuthorization()` and `breathingData(from:to:)` sit on the existing port over the shared `HealthKitBreathing`. A brand without Health has no port, so the sheet hides Apple Watch data. Permission is asked only when the person turns Apple Watch data on.
- **One use case makes the report.** `LoadApneaSignsUseCase` reads the nights with breathing, and with Apple Watch data on, Apple's data and the stages of nights without them. Nothing read from Health is stored.
- **The sheet's view model holds Snoring Patterns' view model** (unchanged) for the second part, with the part shown and the Apple Watch choice stored in the shared `SleepPreferences`.

## Consequences

- In Debug, brands without Snoring Patterns (Nocturne, Dawn, Lite) show its part inside this sheet.
- Apple's data can't be checked in the Simulator; it needs a supported Watch on a device.
- The highlight changes the Debug Settings row's icon tile in three brands' snapshots.

## Alternatives

- **A `BrandConfiguration` value, `false` everywhere** (the first plan): it adds a release switch nobody may turn on yet, and in Debug it would hide the feature from the brands that need trying.
- **A separate Health port:** the existing one already belongs only to brands that link HealthKit.

## Amendment (F17): pause clips

As SleepGuard's ADR 0013 amendment: short clips of pauses are kept only from nights at the sign level, at most 5 per night, deleted when the report finds no signs, when they leave the 30-day window, and when the check is turned off. They have their own audio (SleepAudioKit's ring), so snore detection, snoring clips and the Snore Interrupter are unchanged; `PauseClipTests.measuringBreathingLeavesSnoringUnchanged` checks it. Which clips stay is SleepCore's `PauseClips`; this app decides it in `CommitSessionUseCase` and `PrunePauseClipsUseCase`. Nothing is uploaded and the PDF has no audio.
