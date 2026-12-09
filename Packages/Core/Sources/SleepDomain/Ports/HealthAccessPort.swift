import Foundation
import SleepCore

/// Apple Health, for brands that link it (`SleepHealthAdapter`). A brand without it
/// has no `HealthAccessPort` at all, so its Health settings aren't shown and its
/// nights have no stages. It is also the brand's stage source.
public protocol HealthAccessPort: SleepStageSourcePort {
  /// Asks to read and write sleep. `true` when writing is allowed.
  func requestAuthorization() async -> Bool
  /// Writes the night as time asleep, with its snoring as metadata. A failure
  /// is logged, never thrown: the night is already saved here.
  func save(_ night: Night, summary: NightSummary) async
  /// Asks to read Apple Watch breathing data, separately from sleep, so
  /// people who allowed sleep aren't asked again until they want this.
  func requestBreathingAuthorization() async
  /// Apple Watch Breathing Disturbances and Apple's sleep apnea notifications
  /// between the dates (iOS 18). `.none` when there are none, reading isn't
  /// allowed (Health doesn't say which) or reading fails. Never stored.
  func breathingData(from start: Date, to end: Date) async -> AppleBreathingData
}
