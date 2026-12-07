import Foundation
import SleepCore
import SleepDomainTestSupport
import Testing
@testable import SleepDomain

/// Measurements follow the Snoring Patterns setting; the report is SleepCore's.
struct MeasureSnoresUseCaseTests {
  private let measured = ClipMeasurement(quality: .good, measuredDuration: 60, snores: [], intervals: [])

  private static func night(clips: Int) -> Night {
    Sample.night(events: (0..<clips).map { index in
      var event = Sample.event(at: Double(index) * 600)
      event.clipFileName = "\(index).m4a"
      return event
    })
  }

  private static func preferences(on: Bool) -> FakePreferencesStore {
    var preferences = AppPreferences()
    preferences.snoringPatternsEnabled = on
    return FakePreferencesStore(preferences)
  }

  private func measure(
    _ repository: FakeSessionRepository, _ clips: FakeClipSnoreSource, _ preferences: FakePreferencesStore,
    includesRhythm: Bool = true) async throws
  {
    try await MeasureSnoresUseCase(
      sessions: repository, clips: clips, preferences: preferences, clipsDirectory: URL(fileURLWithPath: "/clips"),
      includesRhythm: includesRhythm, now: { Sample.at(86400) })()
  }

  @Test func measuresEveryNewClipOnceNewestFirst() async throws {
    let repository = FakeSessionRepository([Self.night(clips: MeasureSnoresUseCase.batchSize + 2)])
    let clips = FakeClipSnoreSource(measured)
    let preferences = Self.preferences(on: true)

    try await measure(repository, clips, preferences)
    try await measure(repository, clips, preferences)

    #expect(await repository.measurements.count == MeasureSnoresUseCase.batchSize + 2)
    #expect(await clips.requested == (0..<(MeasureSnoresUseCase.batchSize + 2)).reversed().map { "\($0).m4a" })
  }

  @Test func offRemovesWhatWasMeasured() async throws {
    let night = Self.night(clips: 1)
    let repository = FakeSessionRepository([night])
    try await repository.storeMeasurements([night.events[0].id: measured])
    let clips = FakeClipSnoreSource(measured)

    try await measure(repository, clips, Self.preferences(on: false))

    #expect(await repository.measurements.isEmpty)
    #expect(await clips.requested.isEmpty)
  }

  @Test func turnedOffWhileMeasuringKeepsNothing() async throws {
    let repository = FakeSessionRepository([Self.night(clips: 3)])
    let preferences = Self.preferences(on: true)
    let clips = FakeClipSnoreSource(measured, onMeasure: { await preferences.save(AppPreferences()) })

    try await measure(repository, clips, preferences)

    #expect(await repository.measurements.isEmpty)
  }

  @Test func withoutRhythmNoClipIsRead() async throws {
    let clips = FakeClipSnoreSource(measured)
    try await measure(FakeSessionRepository([Self.night(clips: 1)]), clips, Self.preferences(on: true), includesRhythm: false)
    #expect(await clips.requested.isEmpty)
  }

  @Test func aCancelledReadStoresNothing() async throws {
    let repository = FakeSessionRepository([Self.night(clips: 2)])
    try await measure(repository, FakeClipSnoreSource(nil), Self.preferences(on: true))
    #expect(await repository.measurements.isEmpty)
  }
}

struct LoadSnoringPatternsUseCaseTests {
  @Test func theReportIsSleepCoresOnTheStoredNights() async throws {
    let now = Sample.at(86400)
    let nights = (0..<6).map { day in
      let start = Sample.start.addingTimeInterval(-Double(day) * 86400)
      let event = NightEvent(start: start.addingTimeInterval(3600), duration: 1200, intensity: .light)
      return Night(start: start, end: start.addingTimeInterval(8 * 3600), events: [event])
    }
    let result = try await LoadSnoringPatternsUseCase(sessions: FakeSessionRepository(nights), now: { now })()

    #expect(result == SnoringPatterns.make(from: nights.reversed().map { MeasuredNight(night: $0) }, now: now))
    guard case .report = result else { Issue.record("Expected a report, got \(result)"); return }
  }
}
