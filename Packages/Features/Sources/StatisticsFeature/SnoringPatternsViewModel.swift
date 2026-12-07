import Foundation
import Observation
import SleepCore
import SleepDomain

public struct SnoringPatternsDependencies {
  public var preferences: any PreferencesStorePort
  public var loadPatterns: LoadSnoringPatternsUseCase
  /// Brings the clip measurements in line with the setting (`MeasureSnoresUseCase`).
  public var measureSnores: @MainActor () async -> Void

  public init(
    preferences: any PreferencesStorePort, loadPatterns: LoadSnoringPatternsUseCase,
    measureSnores: @escaping @MainActor () async -> Void)
  {
    self.preferences = preferences
    self.loadPatterns = loadPatterns
    self.measureSnores = measureSnores
  }
}

public struct SnoringPatternsRoutes {
  /// The sheet's own close button.
  public var close: @MainActor () -> Void

  public init(close: @escaping @MainActor () -> Void) {
    self.close = close
  }
}

/// The Snoring Patterns sheet: the report, and turning it on and off.
@MainActor
@Observable
public final class SnoringPatternsViewModel {
  public enum State: Equatable {
    /// Not turned on: what the report is, and Turn On.
    case off
    case loading
    case loaded(SnoringPatternResult)
    case failed
  }

  public private(set) var state: State = .loading
  /// The last load or change. Goes on when the sheet closes; awaited by tests.
  public private(set) var working: Task<Void, Never>?
  let dependencies: SnoringPatternsDependencies
  let routes: SnoringPatternsRoutes

  public init(dependencies: SnoringPatternsDependencies, routes: SnoringPatternsRoutes) {
    self.dependencies = dependencies
    self.routes = routes
  }

  public func load() {
    replaceWork { model in
      if await model.dependencies.preferences.load().snoringPatternsEnabled {
        await model.loadReport()
      } else {
        model.show(.off)
      }
    }
  }

  public func turnOn() {
    set(true, showing: .loading)
  }

  public func turnOff() {
    set(false, showing: .off)
  }

  public func close() {
    routes.close()
  }

  private func set(_ isOn: Bool, showing state: State) {
    self.state = state
    replaceWork { model in
      let store = model.dependencies.preferences
      var stored = await store.load()
      stored.snoringPatternsEnabled = isOn
      await store.save(stored)
      if isOn { await model.loadReport() } else { await model.dependencies.measureSnores() }
    }
  }

  /// The report from what is stored, then again once new clips are measured.
  private func loadReport() async {
    await showReport()
    await dependencies.measureSnores()
    await showReport()
  }

  private func showReport() async {
    do {
      try await show(.loaded(dependencies.loadPatterns()))
    } catch {
      show(.failed)
    }
  }

  /// Nothing from work that was replaced.
  private func show(_ state: State) {
    if !Task.isCancelled { self.state = state }
  }

  /// Cancels the work before it and waits for its end, so settings are
  /// written in order.
  private func replaceWork(_ work: @escaping @MainActor (SnoringPatternsViewModel) async -> Void) {
    let previous = working
    previous?.cancel()
    working = Task {
      await previous?.value
      await work(self)
    }
  }
}
