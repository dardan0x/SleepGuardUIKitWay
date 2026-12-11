import Foundation
import SleepCore
import SleepDomainTestSupport
import Testing
@testable import SleepDomain

/// Pause clips (Sleep Apnea Signs, F17): saved while a night records, kept
/// only from a night at the sign level, deleted when no longer needed, and
/// listed for the sheet. Nights made up from numbers; none is a medical case.
struct PauseClipTests {
  private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

  private func clip(_ start: TimeInterval, lasting duration: TimeInterval, _ name: String) -> PauseClip {
    PauseClip(pause: .init(start: start, end: start + duration), fileName: name)
  }

  /// A night `daysAgo`, heard for four hours with `pauses` 20-second pauses.
  private func night(daysAgo: Double, pauses: Int, clips: [PauseClip]? = nil) -> Night {
    let start = now.addingTimeInterval(-daysAgo * 24 * 3600)
    let step = 4 * 3600 / Double(max(pauses, 1))
    return Night(
      start: start, end: start.addingTimeInterval(8 * 3600), events: [],
      breathing: NightBreathing(
        version: BreathingPauseFinder.version, heard: [.init(start: 0, end: 4 * 3600)],
        pauses: (0..<pauses).map { .init(start: Double($0) * step + 1, end: Double($0) * step + 21) }, clips: clips))
  }

  // MARK: - Recording

  @Test func aPauseIsSavedOnceTheBreathingAfterItIsRecorded() async throws {
    let capture = await FakeAudioCapture()
    let session = RecordingSession(capture: capture, settings: .init(measuresBreathing: true), start: Sample.start)
    _ = try await session.start()
    // A breath every 4 s in a room at about -75 dB, a 25-second quiet, then
    // breathing again (the levels `BreathingPauseFinderTests` uses).
    var time = 0.0
    func send(_ seconds: Double, _ level: (Double) -> Double) async {
      let end = time + seconds
      while time < end {
        time += 0.05
        await capture.send(CaptureSample(
          time: Sample.at(time), db: -60, peakDB: -60, spectralScore: 0, snoreConfidence: 0, speechConfidence: 0,
          breathingDB: level(time)))
      }
    }
    func breathe(for seconds: Double) async {
      let from = time
      await send(seconds) { t in (t - from).truncatingRemainder(dividingBy: 4) < 1.5 ? -55 : -75 + 0.8 * sin(t * 34) }
    }
    await breathe(for: 180)
    await send(25) { t in -75 + 0.8 * sin(t * 34) }
    await breathe(for: 40)

    let draft = await session.stop(at: Sample.at(time))

    let pause = try #require(draft.breathing?.pauses.first)
    let requests = await capture.pauseClipRequests
    #expect(requests.count == 1)
    #expect(requests.first?.lowerBound == Sample.at(PauseClips.span(of: pause).start))
    #expect(draft.breathing?.clips?.map(\.pause) == [pause])
    #expect(draft.events.isEmpty)
  }

  /// The same sound with the check off and on gives the same snoring: pause
  /// clips have their own audio and never reach detection or event clips.
  @Test(arguments: [false, true]) func measuringBreathingLeavesSnoringUnchanged(_ measures: Bool) async throws {
    func record(measuresBreathing: Bool) async throws -> (events: [String], clipCalls: Int, pauseRequests: Int) {
      let capture = await FakeAudioCapture()
      let session = RecordingSession(
        capture: capture, settings: .init(measuresBreathing: measuresBreathing), start: Sample.start)
      _ = try await session.start()
      var time = 0.0
      for round in 0..<4 {
        let snoring = round % 2 == 0
        for _ in 0..<200 { // 10 s
          time += 0.05
          let breath = time.truncatingRemainder(dividingBy: 4) < 1.5 ? -55.0 : -75.0
          await capture.send(CaptureSample(
            time: Sample.at(time), db: snoring ? -35 : -60, peakDB: snoring ? -33 : -60, spectralScore: 0,
            snoreConfidence: snoring ? 0.6 : 0, speechConfidence: 0, breathingDB: breath))
        }
      }
      let draft = await session.stop(at: Sample.at(time))
      let calls = await MainActor.run { capture.calls.filter { $0 != .savePauseClip }.count }
      let events = draft.events.map { "\($0.start) \($0.duration) \($0.intensity) \($0.clipFileName != nil)" }
      return (events, calls, await capture.pauseClipRequests.count)
    }
    let off = try await record(measuresBreathing: false)
    let other = try await record(measuresBreathing: measures)
    #expect(!off.events.isEmpty)
    #expect(other.events == off.events)
    #expect(other.clipCalls == off.clipCalls)
    #expect(off.pauseRequests == 0)
  }

  // MARK: - Saving

  @Test func aNightAtTheSignLevelKeepsItsLongestClips() async throws {
    let clips = (0..<7).map { clip(Double($0) * 1000, lasting: Double(15 + $0), "pause-\($0).m4a") }
    let repository = FakeSessionRepository()
    let recorded = night(daysAgo: 1, pauses: 40, clips: clips)

    try await CommitSessionUseCase(sessions: repository, checkpoints: FakeRecordingCheckpointStore(recorded))(recorded)

    #expect(await repository.sessions[recorded.id]?.breathing?.clips == Array(clips.suffix(5)))
  }

  @Test func aNightBelowTheSignLevelKeepsNone() async throws {
    let repository = FakeSessionRepository()
    let recorded = night(daysAgo: 1, pauses: 39, clips: [clip(100, lasting: 30, "pause-a.m4a")])

    try await CommitSessionUseCase(sessions: repository, checkpoints: FakeRecordingCheckpointStore(recorded))(recorded)

    let saved = await repository.sessions[recorded.id]?.breathing
    #expect(saved?.clips == nil)
    #expect(saved?.pauses.count == 39)
  }

  // MARK: - Later

  private func prune(_ nights: [Night], checkOn: Bool) async throws -> (FakeSessionRepository, FakeSessionFileStore) {
    let repository = FakeSessionRepository(nights)
    let files = FakeSessionFileStore()
    var preferences = AppPreferences()
    preferences.apneaSignsEnabled = checkOn
    try await PrunePauseClipsUseCase(
      sessions: repository, files: files, preferences: FakePreferencesStore(preferences), now: { [now] in now })()
    return (repository, files)
  }

  @Test func whileTheCheckIsOffEveryClipGoes() async throws {
    let recent = night(daysAgo: 1, pauses: 40, clips: [clip(100, lasting: 20, "pause-a.m4a")])
    let (repository, files) = try await prune([recent], checkOn: false)
    #expect(await files.removed == ["pause-a.m4a"])
    #expect(await repository.sessions[recent.id]?.breathing?.clips == nil)
  }

  @Test func clipsOutsideTheWindowGoAndTheRestStay() async throws {
    let old = night(daysAgo: 31, pauses: 40, clips: [clip(100, lasting: 20, "pause-old.m4a")])
    let recent = night(daysAgo: 1, pauses: 40, clips: [clip(100, lasting: 20, "pause-new.m4a")])
    let (repository, files) = try await prune([old, recent], checkOn: true)
    #expect(await files.removed == ["pause-old.m4a"])
    #expect(await repository.sessions[recent.id]?.breathing?.clips?.map(\.fileName) == ["pause-new.m4a"])
  }

  @Test func whenTheReportFindsNoSignsEveryClipGoes() async throws {
    let withClips = night(daysAgo: 1, pauses: 40, clips: [clip(100, lasting: 20, "pause-a.m4a")])
    let quiet = (2...7).map { night(daysAgo: Double($0), pauses: 0) }
    let (_, files) = try await prune([withClips] + quiet, checkOn: true)
    #expect(await files.removed == ["pause-a.m4a"])
  }

  @Test func deletingOrDiscardingANightTakesItsPauseClips() async throws {
    let recorded = night(daysAgo: 1, pauses: 40, clips: [clip(100, lasting: 20, "pause-a.m4a")])
    let files = FakeSessionFileStore()
    try await DeleteSessionUseCase(sessions: FakeSessionRepository([recorded]), files: files)(recorded.id)
    #expect(await files.removed == ["pause-a.m4a"])

    let discarded = FakeSessionFileStore()
    await DiscardRecordingUseCase(checkpoints: FakeRecordingCheckpointStore(recorded), files: discarded)(recorded)
    #expect(await discarded.removed == ["pause-a.m4a"])
  }

  @Test func theSheetListsTheNewestClipsNewestNightFirst() async throws {
    let older = night(daysAgo: 3, pauses: 40, clips: (0..<5).map { clip(Double($0) * 100, lasting: 20, "pause-o\($0).m4a") })
    let newer = night(daysAgo: 1, pauses: 40, clips: (0..<5).map { clip(Double($0) * 100, lasting: 20, "pause-n\($0).m4a") })
    let listed = try await LoadApneaSignsUseCase(
      sessions: FakeSessionRepository([older, newer]), health: nil, now: { [now] in now }).pauseClips()
    #expect(listed.map(\.fileName) == (0..<5).map { "pause-n\($0).m4a" } + ["pause-o0.m4a"])
    #expect(listed.first?.start == newer.start.addingTimeInterval(0))
    #expect(listed.first?.duration == 20)
  }
}
