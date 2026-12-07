import FactoryKit
import ScreenKit
import SleepCore
import SleepDomain
import SleepStrings
import Testing
import UIKit
@testable import AppShell
@testable import HistoryFeature
@testable import SessionDetailFeature
@testable import SettingsFeature
@testable import StatisticsFeature

/// Each screen as the running brand draws it, from its factory over fakes
/// (ADR 0015). The view model loads first, then the picture is taken, so
/// nothing in it is still loading. Pictures: `__Snapshots__/ScreenSnapshotTests/`,
/// one per test and brand.
@MainActor
@Suite(.serialized)
struct ScreenSnapshotTests {
  @Test func historyEmpty() async throws {
    let screen = try #require(
      HistoryScreenFactory(container: ScreenSnapshots.container(nights: [])).make(routes: HistoryRoutes(openNight: { _ in }))
        as? HistoryViewController)
    await observe(screen.viewModel)
    try await ScreenSnapshots.assertMatches(screen)
  }

  @Test func historyLoaded() async throws {
    let screen = try #require(
      HistoryScreenFactory(container: ScreenSnapshots.container()).make(routes: HistoryRoutes(openNight: { _ in }))
        as? HistoryViewController)
    await observe(screen.viewModel)
    try await ScreenSnapshots.assertMatches(screen)
  }

  @Test func sessionDetail() async throws {
    let night = try #require(ScreenSnapshots.nights.first)
    let screen = try #require(
      SessionDetailFactory(container: ScreenSnapshots.container()).make(
        night: night.summary(), report: BarItemActivity(label: Strings.a11yExportReport), onReport: {}, onDelete: {},
        routes: SessionDetailRoutes(showAllEvents: { _, _ in }, playEvents: { _, _ in }, showStagesInfo: { _ in }, shareEvent: { _ in }))
        as? SessionDetailViewController)
    await screen.viewModel.load()
    try await ScreenSnapshots.assertMatches(screen, largeTitle: false)
  }

  /// Built here, not by `StatisticsFactory`: its view model needs a fixed "now".
  @Test func lastSevenNights() async throws {
    let container = try ScreenSnapshots.container()
    let viewModel = NightsViewModel(
      dependencies: StatisticsDependencies(nights: container.sessionRepository()), routes: NightListRoutes(openNight: { _ in }),
      calendar: ScreenSnapshots.calendar, now: { ScreenSnapshots.today })
    let observing = Task { await viewModel.observe() }
    await ScreenSnapshots.until { viewModel.nights != nil }
    observing.cancel()
    let screen = LastSevenNightsViewController(
      viewModel: viewModel, theme: container.theme(), chrome: ScreenChrome(title: Strings.statsTrendsLastSevenNights))
    try await ScreenSnapshots.assertMatches(screen, largeTitle: false)
  }

  @Test func settings() async throws {
    let screen = try #require(
      SettingsFactory(container: ScreenSnapshots.container()).make(
        routes: SettingsRoutes(openProfile: {}, openSystemSettings: {}, rateApp: nil, addSampleNights: {}))
        as? SettingsViewController)
    await screen.viewModel.load()
    try await ScreenSnapshots.assertMatches(screen)
  }

  /// Only in a brand that has it.
  @Test func snoringPatterns() async throws {
    let container = try ScreenSnapshots.container()
    guard container.brand().configuration.snoringPatterns else { return }
    container.loadSnoringPatterns.register {
      LoadSnoringPatternsUseCase(sessions: container.sessionRepository(), now: { ScreenSnapshots.today })
    }
    let screen = try #require(
      StatisticsFactory(container: container).makeSnoringPatterns(routes: SnoringPatternsRoutes(close: {}))
        as? SnoringPatternsViewController)
    screen.viewModel.turnOn()
    await screen.viewModel.working?.value
    try await ScreenSnapshots.assertMatches(screen, largeTitle: false)
  }

  /// Follows the nights until the list has arrived.
  private func observe(_ viewModel: HistoryViewModel) async {
    let observing = Task { await viewModel.observe() }
    await ScreenSnapshots.until { viewModel.state != .loading }
    observing.cancel()
  }
}
