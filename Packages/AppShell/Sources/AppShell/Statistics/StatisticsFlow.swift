import Foundation
import ScreenKit
import SettingsFeature
import SleepCore
import SleepDomain
import SleepLogging
import StatisticsFeature
import UIKit

/// The Statistics tab: the dashboard, Trends, Last 7 Nights, the calendar, and
/// a night's detail. Starting a recording isn't this tab's job: it goes up to
/// `AppCoordinator`, which owns the recording flow.
final class StatisticsFlow: NightDetailHosting {
  let tab = AppTab.statistics
  let navigator: any Navigator
  let nightDetail: NightDetailNavigation
  private let screens: StatisticsFactory
  private let settings: SettingsFactory
  /// Whether the brand has Snoring Patterns.
  private let hasSnoringPatterns: Bool
  private let preferences: any PreferencesStorePort
  private let onStartRecording: @MainActor () -> Void
  /// Counting a dismissed profile prompt; awaited by tests.
  private(set) var dismissing: Task<Void, Never>?

  init(
    navigator: any Navigator,
    screens: StatisticsFactory,
    settings: SettingsFactory,
    hasSnoringPatterns: Bool,
    preferences: any PreferencesStorePort,
    nightDetail: NightDetailNavigation,
    onStartRecording: @escaping @MainActor () -> Void)
  {
    self.navigator = navigator
    self.screens = screens
    self.settings = settings
    self.hasSnoringPatterns = hasSnoringPatterns
    self.preferences = preferences
    self.nightDetail = nightDetail
    self.onStartRecording = onStartRecording
  }

  func start() {
    var openSnoringPatterns: (@MainActor () -> Void)?
    if hasSnoringPatterns {
      openSnoringPatterns = { [weak self] in self?.showSnoringPatterns() }
    }
    #if DEBUG
    let openApneaSigns: (@MainActor () -> Void)? = { [weak self] in self?.showApneaSigns() }
    #else
    let openApneaSigns: (@MainActor () -> Void)? = nil
    #endif
    navigator.setRoot(screens.makeDashboard(
      routes: StatisticsRoutes(
        startRecording: { [weak self] in self?.onStartRecording() },
        showTrends: { [weak self] in self?.showTrends() },
        showCalendar: { [weak self] in self?.showCalendar() },
        showLastSevenNights: { [weak self] in self?.showLastSevenNights() },
        showStagesInfo: { [weak self] stages in self?.nightDetail.showStagesInfo(stages) },
        showSnoringPatterns: openSnoringPatterns,
        showApneaSigns: openApneaSigns,
        openProfile: { [weak self] in self?.openProfile() },
        dismissProfilePrompt: { [weak self] in self?.dismissProfilePrompt() })))
  }

  /// The profile editor, as from Settings.
  private func openProfile() {
    navigator.present(style: .sheet(detents: [.large])) { close in
      settings.makeProfileEditor(routes: ProfileEditorRoutes(close: close))
    }
  }

  private func showSnoringPatterns() {
    navigator.present(style: .sheet(detents: [.large])) { close in
      screens.makeSnoringPatterns(routes: SnoringPatternsRoutes(close: close))
    }
  }

  /// Sleep Apnea Signs (Debug builds), with Snoring Patterns as its second part.
  private func showApneaSigns() {
    navigator.present(style: .sheet(detents: [.large])) { close in
      screens.makeApneaSigns(routes: ApneaSignsRoutes(
        close: close, share: { [weak self] report in self?.share(report) }))
    }
  }

  /// The report as a PDF, in the share sheet over the Sleep Apnea Signs sheet.
  private func share(_ report: ApneaSignsReport) {
    do {
      let url = try ApneaSignsExport.write(
        report, appName: NightDetailNavigation.appName, to: FileManager.default.temporaryDirectory)
      navigator.present(ShareSheet.make(url), style: .sheet(detents: [.medium, .large]))
    } catch {
      Log.storage.error("Sleep apnea signs PDF not made: \(error.localizedDescription, privacy: .public)")
    }
  }

  private func dismissProfilePrompt() {
    dismissing = Task { [preferences] in
      var stored = await preferences.load()
      stored.profilePromptDismissCount += 1
      await preferences.save(stored)
    }
  }

  private func showTrends() {
    navigator.push(screens.makeTrends())
  }

  /// Internal: a link opens it too (`AppRoute.lastSevenNights`).
  func showLastSevenNights() {
    navigator.push(screens.makeLastSevenNights(routes: nightListRoutes))
  }

  private func showCalendar() {
    navigator.push(screens.makeCalendar(routes: nightListRoutes))
  }

  private var nightListRoutes: NightListRoutes {
    NightListRoutes(openNight: { [weak self] night in self?.nightDetail.show(night) })
  }
}
