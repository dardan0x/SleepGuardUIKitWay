import Foundation
import SleepDomain
import SleepGuardDesignKit

/// What a brand target supplies to the shell. Each brand implements it in its
/// own `Apps/<Brand>/Sources/Brand.swift`; a brand that misses a requirement
/// does not compile.
///
/// Requirements are added when the shell first needs something that differs
/// per brand: a plain value goes into `configuration`; a capability that needs
/// a framework only some brands link (HealthKit) is a method that makes its
/// port, or returns `nil`. No requirement has a default, so a brand can't
/// forget one.
public nonisolated protocol BrandComposition: Sendable {
  var configuration: BrandConfiguration { get }

  /// Apple Health for this brand, from `SleepHealthAdapter`, or `nil` if it
  /// doesn't link HealthKit: no Health rows in Settings, and nights aren't
  /// written there. The container calls it and keeps the result.
  func makeHealthAccess() -> (any HealthAccessPort)?
}

/// The runtime differences between brands, as plain values. Build-time
/// identity (bundle id, display name, URL scheme, app group) lives in the
/// Tuist brand list and reaches the app through Info.plist, so it isn't
/// repeated here.
public nonisolated struct BrandConfiguration: Sendable {
  public var theme: Theme
  /// The tab bar, in order.
  public var tabs: [AppTab]
  /// The App Store id, once the brand is published: Settings shows
  /// "Rate on App Store" only then.
  public var appStoreID: String?
  /// The Snore Interrupter: a melody when snoring is detected, with its
  /// prestart row and bedside controls. Every brand links the audio it
  /// needs, so this is a value, not a port.
  public var snoreInterrupter: Bool
  /// Snoring Patterns: the opt-in report, its card on Statistics and its
  /// Settings row.
  public var snoringPatterns: Bool
  /// The page the Learn tab shows; `nil`: "No content available". Only read
  /// when `tabs` has `.learn`.
  public var learnURL: URL?

  /// Every value is stated by each brand: a capability can't be forgotten.
  public init(
    theme: Theme, tabs: [AppTab], appStoreID: String?, snoreInterrupter: Bool, snoringPatterns: Bool,
    learnURL: URL?)
  {
    precondition(!tabs.isEmpty, "A brand needs at least one tab")
    self.theme = theme
    self.tabs = tabs
    self.appStoreID = appStoreID
    self.snoreInterrupter = snoreInterrupter
    self.snoringPatterns = snoringPatterns
    self.learnURL = learnURL
  }
}

public nonisolated enum AppTab: String, CaseIterable, Sendable {
  case statistics
  case history
  case settings
  case learn
}
