import Foundation
import SleepCore

/// The Sleep Apnea Signs report on the last 30 days: the nights recorded with
/// the check on, and with Apple Watch data on, Apple's breathing data and the
/// sleep stages of nights that have none. Read and made by SleepCore's
/// `ApneaSigns.report` (the same as SleepGuard's); nothing read from Health is
/// stored.
public struct LoadApneaSignsUseCase: Sendable {
  private let sessions: any SessionRepositoryPort
  /// `nil` in brands without Apple Health.
  private let health: (any HealthAccessPort)?
  private let now: @Sendable () -> Date

  public init(
    sessions: any SessionRepositoryPort, health: (any HealthAccessPort)?, now: @escaping @Sendable () -> Date = { Date() })
  {
    self.sessions = sessions
    self.health = health
    self.now = now
  }

  public func callAsFunction(usesAppleWatch: Bool) async throws -> ApneaSignsReport {
    let now = now()
    let nights = try await sessions.measuredNights(since: ApneaSigns.windowStart(now: now)).map(\.night)
    return await ApneaSigns.report(
      on: nights, usesAppleWatch: usesAppleWatch && health != nil, now: now,
      stages: { night in (try? await health?.stages(from: night.start, to: night.end)) ?? [] },
      apple: { from, to in await health?.breathingData(from: from, to: to) ?? .none })
  }

  /// The newest kept pause clips in the window, newest night first: a few to
  /// listen to, not every night's.
  public func pauseClips(limit: Int = 6) async throws -> [NightPauseClip] {
    let nights = try await sessions.measuredNights(since: ApneaSigns.windowStart(now: now())).map(\.night)
    return Array(nights.reversed().lazy.flatMap { night in
      (night.breathing?.clips ?? []).map {
        NightPauseClip(fileName: $0.fileName, start: night.start.addingTimeInterval($0.pause.start), duration: $0.pause.duration)
      }
    }.prefix(limit))
  }
}

/// A kept pause clip, as the sheet lists it.
public struct NightPauseClip: Equatable, Sendable {
  public let fileName: String
  /// When the pause began.
  public let start: Date
  /// How long the quiet lasted.
  public let duration: TimeInterval

  public init(fileName: String, start: Date, duration: TimeInterval) {
    self.fileName = fileName
    self.start = start
    self.duration = duration
  }
}
