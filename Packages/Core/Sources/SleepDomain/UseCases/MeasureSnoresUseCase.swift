import Foundation
import SleepCore

/// Brings the stored clip measurements in line with the Snoring Patterns
/// setting: on, the report's clips that have none are measured, newest first;
/// off, every measurement is removed.
///
/// Run it before the storage limits, which delete clips. Results are stored in
/// batches, so a run that is cut short goes on where it stopped. Nothing is
/// measured while the report leaves rhythm out (`SnoringPatterns.includesRhythm`),
/// the only finding that needs it.
public struct MeasureSnoresUseCase: Sendable {
  public static let batchSize = 10

  private let sessions: any SessionRepositoryPort
  private let clips: any ClipSnoreSourcePort
  private let preferences: any PreferencesStorePort
  private let clipsDirectory: URL
  private let includesRhythm: Bool
  private let now: @Sendable () -> Date

  public init(
    sessions: any SessionRepositoryPort,
    clips: any ClipSnoreSourcePort,
    preferences: any PreferencesStorePort,
    clipsDirectory: URL,
    includesRhythm: Bool = SnoringPatterns.includesRhythm,
    now: @escaping @Sendable () -> Date = { Date() })
  {
    self.sessions = sessions
    self.clips = clips
    self.preferences = preferences
    self.clipsDirectory = clipsDirectory
    self.includesRhythm = includesRhythm
    self.now = now
  }

  public func callAsFunction() async throws {
    guard await isOn() else { return try await sessions.removeMeasurements() }
    guard includesRhythm else { return }
    var batch: [NightEvent.ID: ClipMeasurement] = [:]
    for clip in try await sessions.clipsToMeasure(since: SnoringPatterns.windowStart(now: now())) {
      let url = clipsDirectory.appendingPathComponent(clip.fileName)
      guard let measurement = await clips.measure(url, eventDuration: clip.eventDuration) else { break }
      batch[clip.eventID] = measurement
      if batch.count == Self.batchSize {
        try await sessions.storeMeasurements(batch)
        batch = [:]
        guard await isOn() else { break }
      }
    }
    if !batch.isEmpty { try await sessions.storeMeasurements(batch) }
    // Turned off meanwhile: what this run stored goes too.
    if await !isOn() { try await sessions.removeMeasurements() }
  }

  private func isOn() async -> Bool {
    await preferences.load().snoringPatternsEnabled
  }
}
