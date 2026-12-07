import Foundation
import SleepCore
import SleepDomain
import SleepDomainTestSupport
import Testing
@testable import StatisticsFeature

/// Off until turned on; on shows the report; the setting is stored before
/// clips are measured or measurements removed.
@MainActor
struct SnoringPatternsViewModelTests {
  private func viewModel(
    _ store: FakePreferencesStore, sessions: FakeSessionRepository = FakeSessionRepository(),
    measure: @escaping @MainActor () async -> Void = {}) -> SnoringPatternsViewModel
  {
    SnoringPatternsViewModel(
      dependencies: SnoringPatternsDependencies(
        preferences: store, loadPatterns: LoadSnoringPatternsUseCase(sessions: sessions), measureSnores: measure),
      routes: SnoringPatternsRoutes(close: {}))
  }

  private func store(on: Bool) -> FakePreferencesStore {
    var preferences = AppPreferences()
    preferences.snoringPatternsEnabled = on
    return FakePreferencesStore(preferences)
  }

  private func isLoaded(_ viewModel: SnoringPatternsViewModel) -> Bool {
    if case .loaded = viewModel.state { true } else { false }
  }

  @Test func offShowsTheIntro() async {
    let viewModel = viewModel(store(on: false))
    viewModel.load()
    await viewModel.working?.value
    #expect(viewModel.state == .off)
  }

  @Test func turningOnStoresItThenMeasuresAndShowsTheReport() async {
    let store = store(on: false)
    var seen: [Bool] = []
    let viewModel = viewModel(store, measure: { await seen.append(store.preferences.snoringPatternsEnabled) })
    viewModel.turnOn()
    #expect(viewModel.state == .loading)
    await viewModel.working?.value
    #expect(isLoaded(viewModel))
    #expect(seen == [true])
  }

  @Test func turningOffStoresItThenRemovesTheMeasurements() async {
    let store = store(on: true)
    var seen: [Bool] = []
    let viewModel = viewModel(store, measure: { await seen.append(store.preferences.snoringPatternsEnabled) })
    viewModel.turnOff()
    #expect(viewModel.state == .off)
    await viewModel.working?.value
    #expect(viewModel.state == .off)
    #expect(seen == [false])
  }

  /// Off right after on: the replaced load doesn't bring the report back.
  @Test func theLastChangeWins() async {
    let store = store(on: false)
    let viewModel = viewModel(store)
    viewModel.turnOn()
    viewModel.turnOff()
    await viewModel.working?.value
    #expect(viewModel.state == .off)
    #expect(await !store.preferences.snoringPatternsEnabled)
  }

  @Test func aFailedReadCanBeTriedAgain() async {
    struct Broken: Error {}
    let sessions = FakeSessionRepository()
    var fails = true
    let viewModel = viewModel(store(on: true), sessions: sessions, measure: {
      if fails { await sessions.failNextCall(with: Broken()) }
    })
    viewModel.load()
    await viewModel.working?.value
    #expect(viewModel.state == .failed)
    fails = false
    viewModel.load()
    await viewModel.working?.value
    #expect(isLoaded(viewModel))
  }
}
