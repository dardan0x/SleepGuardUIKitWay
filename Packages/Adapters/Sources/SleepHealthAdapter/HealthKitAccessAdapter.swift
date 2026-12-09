import Foundation
import SleepCore
import SleepDomain
import SleepHealthKit
import SleepLogging

/// `HealthAccessPort` over the shared `HealthKitSleep` (SleepGuardShared), which
/// decides what a night looks like in Apple Health, the same as SleepGuard:
/// one "asleep" sample with the snoring as metadata; stages read from the
/// staged samples (Apple Watch) inside the night. This adapter adds the
/// port's shape and the logging.
struct HealthKitAccessAdapter: HealthAccessPort {
  private let health = HealthKitSleep()
  private let breathing = HealthKitBreathing()

  func requestAuthorization() async -> Bool {
    do {
      return try await health.requestAuthorization()
    } catch {
      Log.health.error("Health authorization failed: \(error.localizedDescription, privacy: .public)")
      return false
    }
  }

  func stages(from start: Date, to end: Date) async throws -> [SleepStageSegment] {
    try await health.stages(from: start, to: end)
  }

  func save(_ night: Night, summary: NightSummary) async {
    do {
      try await health.save(night, summary: summary)
    } catch {
      Log.health.error("Writing the night to Health failed: \(error.localizedDescription, privacy: .public)")
    }
  }

  func requestBreathingAuthorization() async {
    do {
      try await breathing.requestAuthorization()
    } catch {
      Log.health.error("Breathing authorization failed: \(error.localizedDescription, privacy: .public)")
    }
  }

  func breathingData(from start: Date, to end: Date) async -> AppleBreathingData {
    do {
      return try await breathing.data(from: start, to: end)
    } catch {
      Log.health.error("Reading breathing data failed: \(error.localizedDescription, privacy: .public)")
      return .none
    }
  }
}
