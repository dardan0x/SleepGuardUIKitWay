import Foundation
import SleepCore
import SleepDomain

/// Answers with a fixed measurement and records which files were asked for.
public actor FakeClipSnoreSource: ClipSnoreSourcePort {
  public private(set) var requested: [String] = []
  private let measurement: ClipMeasurement?
  private let onMeasure: @Sendable () async -> Void

  /// `onMeasure` runs during each call (a change made while a clip is read).
  public init(_ measurement: ClipMeasurement?, onMeasure: @escaping @Sendable () async -> Void = {}) {
    self.measurement = measurement
    self.onMeasure = onMeasure
  }

  public func measure(_ url: URL, eventDuration _: TimeInterval) async -> ClipMeasurement? {
    requested.append(url.lastPathComponent)
    await onMeasure()
    return measurement
  }
}
