import Foundation
import SleepCore

/// The Snoring Patterns report on the last 30 days, or what it still needs.
/// Made by SleepCore's `SnoringPatterns` (the same as SleepGuard's) and never
/// stored.
public struct LoadSnoringPatternsUseCase: Sendable {
  private let sessions: any SessionRepositoryPort
  private let now: @Sendable () -> Date

  public init(sessions: any SessionRepositoryPort, now: @escaping @Sendable () -> Date = { Date() }) {
    self.sessions = sessions
    self.now = now
  }

  public func callAsFunction() async throws -> SnoringPatternResult {
    let now = now()
    let nights = try await sessions.measuredNights(since: SnoringPatterns.windowStart(now: now))
    return SnoringPatterns.make(from: nights, now: now)
  }
}
