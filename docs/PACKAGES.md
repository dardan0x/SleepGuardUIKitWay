# Packages: what depends on what

Read from each `Package.swift` (and `Tuist/ProjectDescriptionHelpers/Target+Brand.swift` for the apps) on 2026-12-07, with SleepGuardShared at 0.38.1. The graphs are Mermaid: GitHub draws them, and you can zoom and pan there. In VS Code, use a Mermaid preview extension. Xcode shows only the text.

**An arrow means "depends on".** `A --> B`: A can import B, and B knows nothing about A.

## The whole picture

```mermaid
graph TD
  Apps["Brand apps<br/>SleepGuard, SleepGuardLite, Nocturne, Dawn"]
  AppShell["AppShell<br/>puts the app together"]
  Features["Features<br/>8 screen modules"]
  Adapters["Adapters<br/>storage, audio, Health"]
  Presentation["Presentation<br/>ScreenKit"]
  Core["Core<br/>SleepDomain"]
  Shared["SleepGuardShared<br/>separate repo"]
  Factory["Factory<br/>third party, DI"]

  Apps --> AppShell
  Apps --> Adapters
  Apps --> Core
  Apps --> Shared
  AppShell --> Features
  AppShell --> Adapters
  AppShell --> Presentation
  AppShell --> Core
  AppShell --> Shared
  AppShell --> Factory
  Features --> Presentation
  Features --> Core
  Features --> Shared
  Adapters --> Core
  Adapters --> Shared
  Presentation --> Shared
  Core --> Shared
```

What to notice:

- **Arrows only go down.** There are no cycles.
- **Features and Adapters don't know each other.** A screen asks for a port from `SleepDomain`, an adapter implements it, and AppShell connects the two.
- **Only AppShell uses Factory.**

| Package | In one sentence | Depends on | Used by |
|---|---|---|---|
| [Core](#core) | Ports and use cases | Shared | Adapters, Features, AppShell, apps |
| [Presentation](#presentation) | Base classes for UIKit screens | Shared | Features, AppShell |
| [Adapters](#adapters) | Implements the ports with Apple frameworks | Core, Shared | AppShell, apps |
| [Features](#features) | The screens | Core, Presentation, Shared | AppShell |
| [AppShell](#appshell) | Builds and connects everything | All of the above, Shared, Factory | Apps |
| [SleepGuardShared](#sleepguardshared) | Code shared with the SleepGuard app | Nothing | Everything above |

## How to read a Package.swift

```swift
products:      // what other packages may use
dependencies:  // which other packages this one needs, and where they are
targets:       // the modules, and what each one may import
```

`.package(path: "../Core")` is a folder in this repo. `.package(url: …, exact: "0.38.1")` is downloaded from git at exactly that version. Listing a package isn't enough: each target also names the modules it uses, such as `.product(name: "SleepDomain", package: "Core")`.

Every target uses Swift 6 mode. Targets in Presentation, Features and AppShell also run on the main actor by default. All packages need iOS 17; Core also supports macOS 14, so its tests run without a simulator.

The graphs below leave out test targets.

## Core

The centre of the app: what it can do, with no UI, database or brand.

```mermaid
graph LR
  subgraph Core
    SleepDomain
    SleepDomainTestSupport
  end
  subgraph Shared[SleepGuardShared]
    SleepCore
  end
  SleepDomain --> SleepCore
  SleepDomainTestSupport --> SleepDomain
  SleepDomainTestSupport --> SleepCore
```

- `SleepDomain`: the ports and use cases.
- `SleepDomainTestSupport`: a fake for every port, for tests and previews only.

## Presentation

The bridge between UIKit and SwiftUI. It knows nothing about the app's domain.

```mermaid
graph LR
  subgraph Presentation
    ScreenKit
  end
  subgraph Shared[SleepGuardShared]
    SleepGuardDesignKit
  end
  ScreenKit --> SleepGuardDesignKit
```

- `ScreenKit`: `ScreenController` (the base of every screen), `ScreenChrome` (title and bar items) and `Navigator`.

## Adapters

Each adapter implements domain ports with one kind of Apple technology. They never depend on each other, so a brand can leave one out.

```mermaid
graph LR
  subgraph Adapters
    SleepPersistenceAdapter
    SleepAudioAdapter
    SleepHealthAdapter
  end
  subgraph Core
    SleepDomain
  end
  subgraph Shared[SleepGuardShared]
    SleepStore
    SleepFiles
    SleepSettings
    SleepAudioKit
    SleepMelodies
    SleepHealthKit
    SleepCore
    SleepLogging
  end
  SleepPersistenceAdapter --> SleepDomain
  SleepPersistenceAdapter --> SleepStore
  SleepPersistenceAdapter --> SleepFiles
  SleepPersistenceAdapter --> SleepSettings
  SleepPersistenceAdapter --> SleepCore
  SleepPersistenceAdapter --> SleepLogging
  SleepAudioAdapter --> SleepDomain
  SleepAudioAdapter --> SleepAudioKit
  SleepAudioAdapter --> SleepMelodies
  SleepAudioAdapter --> SleepCore
  SleepAudioAdapter --> SleepLogging
  SleepHealthAdapter --> SleepDomain
  SleepHealthAdapter --> SleepHealthKit
  SleepHealthAdapter --> SleepCore
  SleepHealthAdapter --> SleepLogging
```

- `SleepPersistenceAdapter`: SwiftData, files and UserDefaults.
- `SleepAudioAdapter`: recording, playback and the Snore Interrupter's sounds.
- `SleepHealthAdapter`: Apple Health.

## Features

One module per group of screens. No feature depends on another feature, an adapter or Factory.

```mermaid
graph LR
  subgraph Features
    HistoryFeature
    SessionDetailFeature
    StatisticsFeature
    RecordingFeature
    SettingsFeature
    OnboardingFeature
    BriefingFeature
    LearnFeature
  end
  subgraph Core
    SleepDomain
  end
  HistoryFeature --> SleepDomain
  SessionDetailFeature --> SleepDomain
  StatisticsFeature --> SleepDomain
  RecordingFeature --> SleepDomain
  SettingsFeature --> SleepDomain
```

The graph shows only who uses the domain. The table has every dependency:

| Module | ScreenKit | ContentKit | DesignKit | SleepDomain | SleepCore | SleepStrings |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| `HistoryFeature` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `SessionDetailFeature` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `RecordingFeature` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `SettingsFeature` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `StatisticsFeature` | ✓ | ✓ | ✓ | ✓ | ✓ | |
| `OnboardingFeature` | ✓ | ✓ | ✓ | | ✓ | ✓ |
| `BriefingFeature` | ✓ | ✓ | ✓ | | ✓ | |
| `LearnFeature` | ✓ | ✓ | ✓ | | | |

Onboarding, Briefing and Learn don't use `SleepDomain`: they need no ports or use cases.

## AppShell

The place where everything meets: app lifecycle, navigation, and creating each screen with what it needs.

```mermaid
graph LR
  subgraph AppShellPackage[AppShell package]
    AppShell
    AppShellTestSupport
  end
  subgraph Features
    HistoryFeature
    SessionDetailFeature
    StatisticsFeature
    RecordingFeature
    SettingsFeature
    OnboardingFeature
    BriefingFeature
    LearnFeature
  end
  subgraph Adapters
    SleepPersistenceAdapter
    SleepAudioAdapter
  end
  subgraph Presentation
    ScreenKit
  end
  subgraph Core
    SleepDomain
    SleepDomainTestSupport
  end
  subgraph Shared[SleepGuardShared]
    SleepGuardDesignKit
    SleepCore
    SleepStrings
    SleepFiles
    SleepLogging
    SleepNotifications
  end
  subgraph Factory
    FactoryKit
  end
  AppShell --> HistoryFeature
  AppShell --> SessionDetailFeature
  AppShell --> StatisticsFeature
  AppShell --> RecordingFeature
  AppShell --> SettingsFeature
  AppShell --> OnboardingFeature
  AppShell --> BriefingFeature
  AppShell --> LearnFeature
  AppShell --> SleepPersistenceAdapter
  AppShell --> SleepAudioAdapter
  AppShell --> ScreenKit
  AppShell --> SleepDomain
  AppShell --> SleepGuardDesignKit
  AppShell --> SleepCore
  AppShell --> SleepStrings
  AppShell --> SleepFiles
  AppShell --> SleepLogging
  AppShell --> SleepNotifications
  AppShell --> FactoryKit
  AppShellTestSupport --> AppShell
  AppShellTestSupport --> SleepDomain
  AppShellTestSupport --> SleepDomainTestSupport
  AppShellTestSupport --> ScreenKit
  AppShellTestSupport --> SleepGuardDesignKit
```

- `AppShell`: the app itself, without a brand.
- `AppShellTestSupport`: a navigator spy and a test brand, for tests only.
- **`SleepHealthAdapter` is missing on purpose.** If AppShell linked it, every brand would get HealthKit, including Lite.

## The brand apps

Apps aren't packages, so Tuist links them (`Target+Brand.swift`).

```mermaid
graph LR
  Health["SleepGuard, Nocturne, Dawn"]
  Lite["SleepGuardLite"]
  Common["AppShell, SleepDomain,<br/>SleepPersistenceAdapter, SleepGuardDesignKit"]
  Health --> Common
  Lite --> Common
  Health --> SleepHealthAdapter
```

## SleepGuardShared

A separate repo that the SleepGuard app also uses. It depends on no other package.

```mermaid
graph LR
  SleepGuardContentKit --> SleepGuardDesignKit
  SleepGuardContentKit --> SleepStrings
  SleepGuardContentKit --> SleepCore
  SleepGuardDesignKit --> SleepStrings
  SleepGuardDesignKit --> SleepCore
  SleepNotifications --> SleepStrings
  SleepAudioKit --> SleepMelodies
  SleepAudioKit --> SleepCore
  SleepAudioKit --> SleepLogging
  SleepMelodies --> SleepCore
  SleepStore --> SleepCore
  SleepStore --> SleepLogging
  SleepFiles --> SleepCore
  SleepFiles --> SleepLogging
  SleepSettings --> SleepCore
  SleepHealthKit --> SleepCore
```

| Module | What it holds |
|---|---|
| `SleepCore` | Night values and rules: score, detection |
| `SleepStrings` | The string catalog |
| `SleepGuardDesignKit` | Theme and small SwiftUI components |
| `SleepGuardContentKit` | SwiftUI layouts of whole screens |
| `SleepStore` | The SwiftData database of nights |
| `SleepFiles` | Files on disk, such as the raw log |
| `SleepSettings` | Settings in UserDefaults |
| `SleepAudioKit` | Microphone capture, playback, waveforms |
| `SleepMelodies` | The Snore Interrupter's sound files |
| `SleepHealthKit` | Reading and writing nights in Apple Health |
| `SleepNotifications` | The start-delay notification |
| `SleepLogging` | Logging categories |

## Example: following one screen

How the history list reaches the database without knowing about it:

```mermaid
graph LR
  AppShell -->|creates the screen| HistoryFeature
  AppShell -->|creates the storage| SleepPersistenceAdapter
  HistoryFeature -->|uses a port| SleepDomain
  SleepPersistenceAdapter -->|implements the port| SleepDomain
  SleepPersistenceAdapter -->|stores with| SleepStore
```

## Keeping this up to date

This file is written by hand, so update it when a manifest changes. To see what a package declares now:

```bash
cd Packages/AppShell && swift package dump-package
```
