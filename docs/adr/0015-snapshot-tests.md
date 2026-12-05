# ADR 0015: Screens are snapshot-tested per brand

- **Status:** Accepted
- **Date:** 2026-12-04
- **Tasks:** F14-T1

## Context

Views and controllers had no tests. Their logic lives in view models, item builders and `SleepCore`, so unit tests weren't needed. Nothing checked how a screen *looks*, though, and this is a white-label app: a change to a theme token, a shared view in `SleepGuardContentKit` or a controller's container can break one brand's screens while every test stays green. The brands' themes are private to their app targets (`Apps/<Brand>/Sources/Brand.swift`), so a test in the Features package can't see them.

## Decision

Screens are compared with reference pictures, one per screen and brand, using [swift-snapshot-testing](https://github.com/pointfreeco/swift-snapshot-testing) (pinned `exact: 1.19.7`).

- **Where:** `Apps/HostedTests/ScreenSnapshotTests.swift`, in the hosted test targets. Each `<Brand>HostedTests` runs inside its brand's app, so the same source takes the running brand's real `Theme` and names its pictures after the brand (`historyLoaded.Nocturne.png`). A new brand gets its pictures recorded on its first run, with no `if brand` and no list to update.
- **What is built:** the real factory (`HistoryScreenFactory`, `SessionDetailFactory`, `SettingsFactory`) over a container of fakes, with `SleepCore`'s seeded `SampleNights` at a fixed date. The only exception is Last 7 Nights: its factory takes no clock, so the test builds the view model with a fixed `now`. Permissions read as "not asked" and Health as "not granted". `NSTimeZone.default` is UTC, so dates read the same on every machine.
- **When:** the view model loads first (Observation wakes the test, with no polling), so a picture never shows a loading state. The screen is then shown in its own 390×844 dark window and drawn after 1.5 s, once the content's appear animations (the score ring, 0.8 s) have settled. It is drawn with `drawHierarchy`, so iOS 26's glass controls appear as on screen.
- **Tolerance:** `perceptualPrecision: 0.98`, which absorbs anti-aliasing noise but not a changed colour, radius or layout.
- **Recording:** a missing reference is recorded and the test fails once. To re-record on purpose, run `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=all sh scripts/run-tests.sh hosted`, then review the changed PNGs in the diff.
- **First set:** History (empty, loaded), Session Detail, Last 7 Nights and Settings. That's 5 pictures × 4 brands.

The rule in AGENTS.md changes from "Views and controllers are not unit-tested" to "…not unit-tested; screens are snapshot-tested per brand". Logic still stays out of them.

## Consequences

- A theme, shared-content or container change that alters a brand's screen fails that brand's test. It names the screen and leaves the new picture beside the reference.
- **The pictures are tied to the simulator's iOS version.** They are recorded on the pinned iPhone 16e with iOS 26.2. CI's hosted lane must run on iOS 26.2 too, and moving to a new iOS means re-recording every picture in one reviewed change.
- The suite sleeps 1.5 s per picture (about 8 s per brand), with the main actor free so the animations run: the only time-based wait in the tests. XCTest's `.wait` strategy blocks the main thread, which froze the score ring halfway on one run. The alternative is changing shared animations for tests.
- About 20 PNGs (~200 KB each) live in git, and each brand or screen added adds more.
- The global time zone is set for the hosted test process. The other hosted tests don't depend on it.
- Screens whose view model reads `Date()` itself (the Statistics dashboard, Trends) can't be snapshotted until they take a clock. That's left for a follow-up.
- Loading states are not snapshotted: their spinners are never the same picture twice.

## Alternatives

- **Snapshots in SleepGuardShared**, of the content and components. That would catch shared-view regressions for both apps, but not this app's brands, containers or controllers. It's still worth doing there, separately.
- **Snapshots in the Features package**, with a theme passed in. That's faster (no app), but the brands' themes are private to the apps, so it would test made-up themes.
- **A hand-rolled `ImageRenderer` comparison.** It needs no dependency, but means writing diffing, recording and failure output ourselves, and `ImageRenderer` doesn't draw UIKit controllers.
- **The library's `.image(on: .iPhone13)` on the controller.** It draws before `onAppear` runs (an empty score ring) and renders layers, which drops glass controls (toggles without knobs).
