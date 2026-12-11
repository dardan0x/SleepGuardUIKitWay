import Foundation
import SleepCore

/// Deletes the pause clips (Sleep Apnea Signs) no longer needed: every one
/// while the check is off, every one when the report finds no signs, and
/// those of nights outside its window. SleepCore's `PauseClips` decides, on
/// the phone's own nights (as SleepGuard's `PauseClipCleanup`).
///
/// A use case because it applies a rule and coordinates three ports. The
/// nights forget the clips first, then the files go: if removing fails, what's
/// left is files no night names, which the storage sweep takes.
public struct PrunePauseClipsUseCase: Sendable {
  private let sessions: any SessionRepositoryPort
  private let files: any SessionFileStorePort
  private let preferences: any PreferencesStorePort
  private let now: @Sendable () -> Date

  public init(
    sessions: any SessionRepositoryPort, files: any SessionFileStorePort, preferences: any PreferencesStorePort,
    now: @escaping @Sendable () -> Date = { Date() })
  {
    self.sessions = sessions
    self.files = files
    self.preferences = preferences
    self.now = now
  }

  public func callAsFunction() async throws {
    let isOn = await preferences.load().apneaSignsEnabled
    let nights = try await sessions.measuredNights(since: .distantPast).map(\.night)
    let withClips = nights.filter { $0.breathing?.clips?.isEmpty == false }
    guard !withClips.isEmpty else { return }
    let names: [String]
    if isOn {
      let now = now()
      let outcome = ApneaSigns.make(from: nights, apple: .none, now: now).outcome
      names = PauseClips.expired(in: withClips, outcome: outcome, now: now)
    } else {
      names = withClips.flatMap { $0.breathing?.clips ?? [] }.map(\.fileName)
    }
    guard !names.isEmpty else { return }
    try await sessions.removePauseClips(named: Set(names))
    await files.removeFiles(named: names)
  }
}
