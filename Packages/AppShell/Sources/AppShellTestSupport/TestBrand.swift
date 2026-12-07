import AppShell
import Foundation
import SleepDomain
import SleepDomainTestSupport
import SleepGuardDesignKit

/// A brand for shell tests: any theme, tab list and capabilities.
public nonisolated struct TestBrand: BrandComposition {
  public let configuration: BrandConfiguration
  private let health: (any HealthAccessPort)?

  public init(
    theme: Theme = .sleepGuard, tabs: [AppTab] = AppTab.allCases, health: (any HealthAccessPort)? = nil, appStoreID: String? = nil, snoreInterrupter: Bool = false, snoringPatterns: Bool = false, learnURL: URL? = nil) {
        configuration = BrandConfiguration(
            theme: theme, tabs: tabs, appStoreID: appStoreID,
            snoreInterrupter: snoreInterrupter, snoringPatterns: snoringPatterns, learnURL: learnURL)
        self.health = health
    }

  public func makeHealthAccess() -> (any HealthAccessPort)? {
    health
  }
}
