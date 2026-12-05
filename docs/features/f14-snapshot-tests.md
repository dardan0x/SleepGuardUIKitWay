# F14 — Snapshot tests

How each brand's screens look is tested, beside what they do (ADR 0015).

## What runs

`Apps/HostedTests/ScreenSnapshotTests.swift` runs in every `<Brand>HostedTests`, inside that brand's app, so it uses the brand's real theme. Each test:

1. Builds the screen with its factory over `ScreenSnapshots.container()`: fakes, `SampleNights` before 29 October 2026, UTC, permissions not asked, Health not granted.
2. Lets the view model load (Observation wakes the test; no polling).
3. Shows it in a 390×844 dark window, lets the appear animations settle (1.5 s), draws it with `drawHierarchy`, and compares it with `__Snapshots__/ScreenSnapshotTests/<test>.<Brand>.png` at `perceptualPrecision: 0.98`.

| Screen | Built by | State |
|---|---|---|
| History | `HistoryScreenFactory` | empty, loaded |
| Session Detail | `SessionDetailFactory` | loaded (the newest sample night) |
| Last 7 Nights | the test (fixed `now`) | loaded |
| Settings | `SettingsFactory` | loaded |

## Working with it

- **A new screen:** add one `@Test`; the first run records each brand's picture.
- **An intended change:** `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=all sh scripts/run-tests.sh hosted`, then review the PNGs in the diff.
- **A new brand:** nothing to add; its first run records its pictures.

## Lessons

- XCTest's `.wait` strategy blocks the main thread: SwiftUI's appear animations stop, and the picture catches them anywhere. Sleep with the main actor free instead.
- The library's `.image(on:)` draws before `onAppear` and renders layers (no glass controls). Its `drawHierarchyInKeyWindow` moves the view into the key window and back, which crashed the app when the view was a window. The test draws the window itself.
- A window released right after it is hidden crashes UIKit's deferred `viewDidDisappear`. One window lives for the whole run.
