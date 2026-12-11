import Foundation
import SleepCore
import SleepDomain
import SleepDomainTestSupport
import Testing
@testable import StatisticsFeature

/// Off until turned on; the part shown and the Apple Watch choice are stored;
/// Apple Watch asks Health and exists only with Health.
@MainActor
struct ApneaSignsViewModelTests {
  private func viewModel(
    _ store: FakePreferencesStore, health: FakeHealthAccess? = nil, sessions: FakeSessionRepository = FakeSessionRepository(),
    files: FakeSessionFileStore = FakeSessionFileStore(), player: FakeClipPlayer = FakeClipPlayer(),
    share: @escaping @MainActor (ApneaSignsReport) -> Void = { _ in }) -> ApneaSignsViewModel
  {
    let snoring = SnoringPatternsViewModel(
      dependencies: SnoringPatternsDependencies(
        preferences: store, loadPatterns: LoadSnoringPatternsUseCase(sessions: sessions), measureSnores: {}),
      routes: SnoringPatternsRoutes(close: {}))
    var request: (@MainActor () async -> Void)?
    if let health { request = { await health.requestBreathingAuthorization() } }
    return ApneaSignsViewModel(
      dependencies: ApneaSignsDependencies(
        preferences: store, loadSigns: LoadApneaSignsUseCase(sessions: sessions, health: health),
        requestBreathingAccess: request,
        prunePauseClips: { try? await PrunePauseClipsUseCase(sessions: sessions, files: files, preferences: store)() },
        clipURL: { URL(fileURLWithPath: "/clips/\($0)") }, makePlayer: { player }),
      snoring: snoring, routes: ApneaSignsRoutes(close: {}, share: share))
  }

  private func store(_ change: (inout AppPreferences) -> Void = { _ in }) -> FakePreferencesStore {
    var preferences = AppPreferences()
    change(&preferences)
    return FakePreferencesStore(preferences)
  }

  @Test func offShowsTheIntroOnTheStoredPart() async {
    let viewModel = viewModel(store { $0.apneaSignsShowsSnoring = true })
    viewModel.load()
    await viewModel.working?.value
    #expect(viewModel.state == .off)
    #expect(viewModel.showsSnoring)
  }

  @Test func turningOnStoresItAndShowsTheReportThatShares() async {
    let store = store()
    var shared: [ApneaSignsOutcome] = []
    let viewModel = viewModel(store, share: { shared.append($0.outcome) })
    viewModel.turnOn()
    #expect(viewModel.state == .loading)
    await viewModel.working?.value
    #expect(await store.preferences.apneaSignsEnabled)
    #expect(viewModel.state == .loaded(ApneaSigns.make(from: [], apple: .none, now: Date())))
    viewModel.share()
    #expect(shared == [.notEnoughData])
  }

  @Test func turningOffStoresIt() async {
    let store = store { $0.apneaSignsEnabled = true }
    let viewModel = viewModel(store)
    viewModel.turnOff()
    await viewModel.working?.value
    #expect(viewModel.state == .off)
    #expect(await store.preferences.apneaSignsEnabled == false)
  }

  // MARK: - Pause clips

  /// A recent night with two kept pause clips.
  private func nightWithClips() -> Night {
    let start = Date().addingTimeInterval(-24 * 3600)
    let pauses: [NightBreathing.Span] = [.init(start: 600, end: 625), .init(start: 1200, end: 1220)]
    return Night(
      start: start, end: start.addingTimeInterval(8 * 3600),
      breathing: NightBreathing(
        version: BreathingPauseFinder.version, heard: [.init(start: 0, end: 4 * 3600)], pauses: pauses,
        clips: [PauseClip(pause: pauses[0], fileName: "pause-a.m4a"), PauseClip(pause: pauses[1], fileName: "pause-b.m4a")]))
  }

  @Test func theReportListsPauseClipsThatPlayOneAtATime() async {
    let night = nightWithClips()
    let player = FakeClipPlayer(durations: ["pause-a.m4a": 38, "pause-b.m4a": 33])
    let viewModel = viewModel(
      store { $0.apneaSignsEnabled = true }, sessions: FakeSessionRepository([night]), player: player)
    viewModel.load()
    await viewModel.working?.value
    #expect(viewModel.pauseClips.map(\.fileName) == ["pause-a.m4a", "pause-b.m4a"])
    #expect(viewModel.pauseClips.first?.start == night.start.addingTimeInterval(600))

    viewModel.toggleClip("pause-a.m4a")
    #expect(viewModel.playingClip == "pause-a.m4a")
    #expect(player.calls == [.load("pause-a.m4a"), .play(from: 0, for: 38)])
    viewModel.toggleClip("pause-b.m4a")
    #expect(viewModel.playingClip == "pause-b.m4a")
    player.finish()
    #expect(viewModel.playingClip == nil)
    viewModel.toggleClip("pause-a.m4a")
    viewModel.toggleClip("pause-a.m4a")
    #expect(viewModel.playingClip == nil)
  }

  @Test func turningOffDeletesThePauseClips() async {
    let night = nightWithClips()
    let sessions = FakeSessionRepository([night])
    let files = FakeSessionFileStore()
    let store = store { $0.apneaSignsEnabled = true }
    let viewModel = viewModel(store, sessions: sessions, files: files)
    viewModel.load()
    await viewModel.working?.value
    viewModel.turnOff()
    await viewModel.working?.value
    #expect(viewModel.pauseClips.isEmpty)
    #expect(await files.removed.sorted() == ["pause-a.m4a", "pause-b.m4a"])
    #expect(await sessions.sessions[night.id]?.breathing?.clips == nil)
  }

  @Test func theChosenPartIsStored() async {
    let store = store()
    let viewModel = viewModel(store)
    viewModel.showSnoring(true)
    await viewModel.working?.value
    #expect(await store.preferences.apneaSignsShowsSnoring)
  }

  @Test func appleWatchAsksHealthAndIsStored() async {
    let store = store()
    let health = FakeHealthAccess()
    let viewModel = viewModel(store, health: health)
    viewModel.useAppleWatch(true)
    await viewModel.working?.value
    #expect(viewModel.usesAppleWatch)
    #expect(await store.preferences.apneaSignsUsesAppleWatch)
    #expect(await health.breathingRequests == 1)
  }

  @Test func withoutHealthThereIsNoAppleWatch() async {
    let store = store { $0.apneaSignsUsesAppleWatch = true }
    let viewModel = viewModel(store)
    viewModel.load()
    await viewModel.working?.value
    #expect(viewModel.hasAppleWatch == false)
    #expect(viewModel.usesAppleWatch == false)
  }
}
