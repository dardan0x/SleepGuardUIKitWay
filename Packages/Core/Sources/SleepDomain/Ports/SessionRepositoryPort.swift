import Foundation
import SleepCore

/// Where finished nights are stored. Implemented by `SleepPersistenceAdapter` (SwiftData).
///
/// Every method takes and returns domain values; no storage type crosses it.
public protocol SessionRepositoryPort: Sendable {
  /// Inserts or replaces the night and its summary. The summary is stored with
  /// it so lists never load events; `scoreVersion` (SleepCore's
  /// `SleepScore.cacheVersion(for:)`) says which formula and config made it.
  func save(_ session: Night, summary: NightSummary, scoreVersion: String) async throws

  /// The nights whose stored summary was made by another score version, or
  /// before versions were stored. Reads no events.
  func staleNightIDs(currentVersion: String) async throws -> [Night.ID]

  /// Sets the night's sleep stages and its summary (stages change the score);
  /// events are untouched. Throws `SessionError.notFound`.
  func updateStages(
    of id: Night.ID, stages: [SleepStageSegment], summary: NightSummary, scoreVersion: String) async throws

  /// Replaces stored summaries only (events and stages untouched), in one
  /// write. A night that no longer exists is skipped.
  func updateSummaries(_ summaries: [NightSummary], scoreVersion: String) async throws

  /// The whole night, events included and in time order. Throws
  /// `SessionError.notFound`.
  func session(id: Night.ID) async throws -> Night

  /// Removes the night and its events. Throws `SessionError.notFound`.
  func delete(id: Night.ID) async throws

  /// Removes these nights and their events in one write: all of them, or
  /// none (a failure, or an id that isn't there, which throws
  /// `SessionError.notFound`).
  func delete(ids: [Night.ID]) async throws

  /// Every summary, newest first: the current list, then the new list after
  /// each change. Ends when the caller stops iterating.
  func observeSummaries() async -> AsyncStream<[NightSummary]>

  /// Every night's start and clip files (pause clips too), oldest first:
  /// what the storage limits measure. Reads no other event data.
  func nightFiles() async throws -> [NightFiles]

  /// Forgets the night's clips, its pause clips included: its events keep
  /// everything else. Throws `SessionError.notFound`.
  func removeClips(of id: Night.ID) async throws

  /// Takes these pause clips off every night that has them (Sleep Apnea
  /// Signs); the rest of its breathing stays.
  func removePauseClips(named names: Set<String>) async throws

  /// Snoring clips from `since` on that have no current measurement, newest first.
  func clipsToMeasure(since: Date) async throws -> [ClipToMeasure]

  /// Stores measurements by event. An unreadable clip isn't stored (the next
  /// run tries it again); an event that no longer exists is skipped.
  func storeMeasurements(_ measurements: [NightEvent.ID: ClipMeasurement]) async throws

  /// The nights that started from `since` on with their measurements, oldest
  /// first. A measurement outlives its clip.
  func measuredNights(since: Date) async throws -> [MeasuredNight]

  /// Forgets every measurement.
  func removeMeasurements() async throws

  /// Removes every night and its events.
  func deleteAll() async throws
}

// `NightFiles` (a night's clips and raw recording) is SleepCore's.

public enum SessionError: Error, Equatable {
  case notFound(Night.ID)
}
