import FactoryKit
import ScreenKit
import SleepGuardDesignKit
import SleepStrings
import StatisticsFeature
import UIKit

/// Builds the Statistics screens: dependencies, then the view model, then the
/// screen (ADR 0008). Wiring only.
struct StatisticsFactory {
  let container: Container

  private var dependencies: StatisticsDependencies {
    let shouldAsk = container.shouldAskForProfile()
    return StatisticsDependencies(nights: container.sessionRepository(), asksForProfile: { await shouldAsk() })
  }

  /// The dashboard draws its own title row: no bar.
  func makeDashboard(routes: StatisticsRoutes) -> UIViewController {
    StatisticsViewController(
      viewModel: StatisticsViewModel(dependencies: dependencies, routes: routes), theme: container.theme(),
      chrome: ScreenChrome(title: Strings.tabStatistics, hidesNavigationBar: true))
  }

  /// The sheet draws its own title and close button: no bar.
  func makeSnoringPatterns(routes: SnoringPatternsRoutes) -> UIViewController {
    let measure = container.measureSnores()
    let dependencies = SnoringPatternsDependencies(
      preferences: container.preferencesStore(), loadPatterns: container.loadSnoringPatterns(),
      measureSnores: { await measure.runLoggingFailure() })
    return SnoringPatternsViewController(
      viewModel: SnoringPatternsViewModel(dependencies: dependencies, routes: routes), theme: container.theme(),
      chrome: ScreenChrome(hidesNavigationBar: true))
  }

  /// The sheet draws its own title and close button: no bar.
  func makeApneaSigns(routes: ApneaSignsRoutes) -> UIViewController {
    let measure = container.measureSnores()
    let snoring = SnoringPatternsViewModel(
      dependencies: SnoringPatternsDependencies(
        preferences: container.preferencesStore(), loadPatterns: container.loadSnoringPatterns(),
        measureSnores: { await measure.runLoggingFailure() }),
      routes: SnoringPatternsRoutes(close: routes.close))
    var requestBreathingAccess: (@MainActor () async -> Void)?
    if let health = container.healthAccess() {
      requestBreathingAccess = { await health.requestBreathingAuthorization() }
    }
    let prune = container.prunePauseClips()
    let files = container.sessionFileStore()
    let dependencies = ApneaSignsDependencies(
      preferences: container.preferencesStore(), loadSigns: container.loadApneaSigns(),
      requestBreathingAccess: requestBreathingAccess, prunePauseClips: { await prune.runLoggingFailure() },
      clipURL: { files.url(forFileNamed: $0) }, makePlayer: container.makeClipPlayer())
    return ApneaSignsViewController(
      viewModel: ApneaSignsViewModel(dependencies: dependencies, snoring: snoring, routes: routes),
      theme: container.theme(), chrome: ScreenChrome(hidesNavigationBar: true))
  }

  func makeTrends() -> UIViewController {
    TrendsViewController(
      viewModel: NightsViewModel(dependencies: dependencies), theme: container.theme(),
      chrome: ScreenChrome(title: Strings.statsTrendsTitle))
  }

  func makeLastSevenNights(routes: NightListRoutes) -> UIViewController {
    LastSevenNightsViewController(
      viewModel: NightsViewModel(dependencies: dependencies, routes: routes), theme: container.theme(),
      chrome: ScreenChrome(title: Strings.statsTrendsLastSevenNights))
  }

  func makeCalendar(routes: NightListRoutes) -> UIViewController {
    CalendarViewController(
      viewModel: NightsViewModel(dependencies: dependencies, routes: routes), theme: container.theme(),
      chrome: ScreenChrome(title: Strings.watchCalendar))
  }
}
