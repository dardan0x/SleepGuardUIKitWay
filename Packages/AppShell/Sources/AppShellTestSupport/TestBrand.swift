import AppShell
import Foundation
import SleepDomain
import SleepDomainTestSupport
import SleepGuardDesignKit

/// A brand for shell tests: any theme and tab list.
public nonisolated struct TestBrand: BrandComposition {
  public let configuration: BrandConfiguration

  public init(
    theme: Theme = .sleepGuard, tabs: [AppTab] = AppTab.allCases, health: (any HealthAccessPort)? = nil,
    preferences: any PreferencesStorePort = FakePreferencesStore(), appStoreID: String? = nil, snoreInterrupter: Bool = false, learnURL: URL? = nil)
  {
    configuration = BrandConfiguration(
      theme: theme, tabs: tabs, health: health, preferences: preferences, appStoreID: appStoreID,
      snoreInterrupter: snoreInterrupter, learnURL: learnURL)
  }
}
