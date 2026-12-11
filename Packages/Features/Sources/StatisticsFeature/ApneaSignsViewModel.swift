import Foundation
import Observation
import SleepCore
import SleepDomain

public struct ApneaSignsDependencies {
  public var preferences: any PreferencesStorePort
  public var loadSigns: LoadApneaSignsUseCase
  /// Asks Health for the breathing data; `nil` in brands without Apple Health.
  public var requestBreathingAccess: (@MainActor () async -> Void)?
  /// Deletes the pause clips no longer needed (every one once the check is off).
  public var prunePauseClips: @MainActor () async -> Void
  /// Where a pause clip is, `nil` when it is gone.
  public var clipURL: @MainActor (String) -> URL?
  /// A player for one clip at a time.
  public var makePlayer: @MainActor () -> any ClipPlayerPort

  public init(
    preferences: any PreferencesStorePort, loadSigns: LoadApneaSignsUseCase,
    requestBreathingAccess: (@MainActor () async -> Void)?,
    prunePauseClips: @escaping @MainActor () async -> Void,
    clipURL: @escaping @MainActor (String) -> URL?,
    makePlayer: @escaping @MainActor () -> any ClipPlayerPort)
  {
    self.preferences = preferences
    self.loadSigns = loadSigns
    self.requestBreathingAccess = requestBreathingAccess
    self.prunePauseClips = prunePauseClips
    self.clipURL = clipURL
    self.makePlayer = makePlayer
  }
}

public struct ApneaSignsRoutes {
  /// The sheet's own close button.
  public var close: @MainActor () -> Void
  /// The report as a PDF, in the share sheet.
  public var share: @MainActor (ApneaSignsReport) -> Void

  public init(close: @escaping @MainActor () -> Void, share: @escaping @MainActor (ApneaSignsReport) -> Void) {
    self.close = close
    self.share = share
  }
}

/// The Sleep Apnea Signs sheet (Debug builds): the Breathing report, Snoring
/// Patterns (its own view model, unchanged), which part shows, and Apple
/// Watch data. Signs are listed, never scored (SleepGuard's ADR 0013).
@MainActor
@Observable
public final class ApneaSignsViewModel {
  public enum State: Equatable {
    /// Not turned on: the intro and Turn On.
    case off
    case loading
    case loaded(ApneaSignsReport)
    case failed
  }

  public private(set) var state: State = .loading
  public private(set) var showsSnoring = false
  public private(set) var usesAppleWatch = false
  /// The newest kept pause clips, to listen to under the report.
  public private(set) var pauseClips: [NightPauseClip] = []
  /// The clip playing, by file name.
  public private(set) var playingClip: String?
  private var player: (any ClipPlayerPort)?
  public let snoring: SnoringPatternsViewModel
  /// The last load or change; awaited by tests.
  public private(set) var working: Task<Void, Never>?
  let dependencies: ApneaSignsDependencies
  let routes: ApneaSignsRoutes

  public init(dependencies: ApneaSignsDependencies, snoring: SnoringPatternsViewModel, routes: ApneaSignsRoutes) {
    self.dependencies = dependencies
    self.snoring = snoring
    self.routes = routes
  }

  public var hasAppleWatch: Bool { dependencies.requestBreathingAccess != nil }

  public func load() {
    snoring.load()
    replaceWork { model in
      let stored = await model.dependencies.preferences.load()
      model.showsSnoring = stored.apneaSignsShowsSnoring
      model.usesAppleWatch = stored.apneaSignsUsesAppleWatch && model.hasAppleWatch
      if stored.apneaSignsEnabled { await model.loadReport() } else { model.show(.off) }
    }
  }

  public func turnOn() {
    state = .loading
    update { $0.apneaSignsEnabled = true }
  }

  /// Off deletes the pause clips too.
  public func turnOff() {
    state = .off
    stopClip()
    pauseClips = []
    replaceWork { model in
      var stored = await model.dependencies.preferences.load()
      stored.apneaSignsEnabled = false
      await model.dependencies.preferences.save(stored)
      await model.dependencies.prunePauseClips()
    }
  }

  /// Plays the clip, or stops it when it is the one playing.
  public func toggleClip(_ fileName: String) {
    let wasPlaying = playingClip == fileName
    stopClip()
    guard !wasPlaying, let clip = pauseClips.first(where: { $0.fileName == fileName }),
          let url = dependencies.clipURL(fileName) else { return }
    let player = dependencies.makePlayer()
    do {
      let length = try player.load(url)
      try player.play(from: 0, for: length, onFinish: { [weak self] in self?.stopClip() })
      self.player = player
      playingClip = clip.fileName
    } catch {
      player.stop()
    }
  }

  /// The sheet closed, or another clip starts.
  public func stopClip() {
    player?.stop()
    player = nil
    playingClip = nil
  }

  public func retry() {
    state = .loading
    replaceWork { await $0.loadReport() }
  }

  public func showSnoring(_ isOn: Bool) {
    showsSnoring = isOn
    replaceWork { model in
      var stored = await model.dependencies.preferences.load()
      stored.apneaSignsShowsSnoring = isOn
      await model.dependencies.preferences.save(stored)
    }
  }

  /// Turning it on asks Health for the breathing data.
  public func useAppleWatch(_ isOn: Bool) {
    guard hasAppleWatch else { return }
    usesAppleWatch = isOn
    update(first: isOn ? dependencies.requestBreathingAccess : nil) { $0.apneaSignsUsesAppleWatch = isOn }
  }

  public func share() {
    if case let .loaded(report) = state { routes.share(report) }
  }

  public func close() {
    routes.close()
  }

  /// Saves the change, then shows the report (or the intro). `first` runs
  /// before (asking Health), so the report reads what was allowed.
  private func update(
    first: (@MainActor () async -> Void)? = nil, _ change: @escaping (inout AppPreferences) -> Void)
  {
    replaceWork { model in
      await first?()
      var stored = await model.dependencies.preferences.load()
      change(&stored)
      await model.dependencies.preferences.save(stored)
      if stored.apneaSignsEnabled { await model.loadReport() } else { model.show(.off) }
    }
  }

  private func loadReport() async {
    do {
      let report = try await dependencies.loadSigns(usesAppleWatch: usesAppleWatch)
      let clips = (try? await dependencies.loadSigns.pauseClips()) ?? []
      guard !Task.isCancelled else { return }
      pauseClips = clips
      show(.loaded(report))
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
  private func replaceWork(_ work: @escaping @MainActor (ApneaSignsViewModel) async -> Void) {
    let previous = working
    previous?.cancel()
    working = Task {
      await previous?.value
      await work(self)
    }
  }
}
