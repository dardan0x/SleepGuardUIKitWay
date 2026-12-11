import Foundation
import SleepCore
import SleepDomainTestSupport
import Testing
@testable import SleepDomain

/// The report is SleepCore's; this checks what reaches it: nights with the
/// check on, and Apple's data and stages only when Apple Watch data is on.
struct LoadApneaSignsUseCaseTests {
  private static let now = Sample.at(10 * 24 * 3600)

  /// A night `daysAgo` with breathing heard for 4 hours and `pauses` pauses.
  private static func night(_ daysAgo: Int, pauses: Int = 60, measured: Bool = true) -> Night {
    let start = now.addingTimeInterval(-Double(daysAgo) * 24 * 3600)
    var night = Night(start: start, end: start.addingTimeInterval(8 * 3600))
    if measured {
      night.breathing = NightBreathing(
        version: BreathingPauseFinder.version, heard: [.init(start: 0, end: 4 * 3600)],
        pauses: (0..<pauses).map { .init(start: Double($0) * 200 + 10, end: Double($0) * 200 + 30) })
    }
    return night
  }

  private static func load(
    _ nights: [Night], health: FakeHealthAccess?, usesAppleWatch: Bool) async throws -> ApneaSignsReport
  {
    try await LoadApneaSignsUseCase(sessions: FakeSessionRepository(nights), health: health, now: { now })(
      usesAppleWatch: usesAppleWatch)
  }

  @Test func onlyNightsRecordedWithTheCheckOnCount() async throws {
    let report = try await Self.load((1...5).map { Self.night($0) } + [Self.night(6, measured: false)], health: nil, usesAppleWatch: false)
    #expect(report.coverage.recorded == 5)
    #expect(report.outcome == .signsFound)
  }

  @Test func appleDataIsReadOnlyWhenItsOn() async throws {
    let apple = AppleBreathingData(nights: [], notifications: [Self.now.addingTimeInterval(-3600)])
    let health = FakeHealthAccess(breathing: apple)
    #expect(try await Self.load([], health: health, usesAppleWatch: false).apple == nil)
    #expect(try await Self.load([], health: health, usesAppleWatch: true).signs == [.appleNotification(Self.now.addingTimeInterval(-3600))])
  }

  @Test func watchTimeAwakeIsLeftOutWhenAppleDataIsOn() async throws {
    let awake = [SleepStageSegment(stage: .awake, startOffset: 0, duration: 4 * 3600)]
    let health = FakeHealthAccess(stages: awake)
    let nights = (1...5).map { Self.night($0) }
    #expect(try await Self.load(nights, health: health, usesAppleWatch: false).coverage.heardWell == 5)
    #expect(try await Self.load(nights, health: health, usesAppleWatch: true).coverage.heardWell == 0)
  }
}
