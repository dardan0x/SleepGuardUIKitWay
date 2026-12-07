import Foundation
import SleepCore

/// The snores in a clip (SleepCore's `SnoreSegmenter`). Implemented by
/// `SleepAudioAdapter`, which reads the file.
public protocol ClipSnoreSourcePort: Sendable {
  /// The file at `url`, of an event `eventDuration` long. `nil` when the task
  /// was cancelled; `.unreadable` when the file can't be read.
  func measure(_ url: URL, eventDuration: TimeInterval) async -> ClipMeasurement?
}
