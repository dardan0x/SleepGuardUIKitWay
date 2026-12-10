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
}
