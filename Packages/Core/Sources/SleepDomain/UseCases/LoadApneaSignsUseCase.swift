import Foundation
import SleepCore

/// The Sleep Apnea Signs report on the last 30 days: the nights recorded with
/// the check on, and with Apple Watch data on, Apple's breathing data and the
/// sleep stages of nights that have none. Made by SleepCore's `ApneaSigns`
/// (the same as SleepGuard's); nothing read from Health is stored.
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
    let since = ApneaSigns.windowStart(now: now)
    var nights = try await sessions.measuredNights(since: since).map(\.night).filter { $0.breathing != nil }
    var apple = AppleBreathingData.none
    if usesAppleWatch, let health {
      for index in nights.indices where nights[index].sleepStages.isEmpty {
        nights[index].sleepStages = (try? await health.stages(from: nights[index].start, to: nights[index].end)) ?? []
      }
      apple = await health.breathingData(from: since, to: now)
    }
    return ApneaSigns.make(from: nights, apple: apple, now: now)
  }
}
