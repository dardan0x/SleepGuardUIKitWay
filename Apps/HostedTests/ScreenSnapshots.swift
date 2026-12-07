import FactoryKit
import Foundation
import Observation
import SleepCore
import SleepDomain
import SleepDomainTestSupport
import SnapshotTesting
import Testing
import UIKit
@testable import AppShell

/// What every screen snapshot shares (ADR 0015): the running brand, a
/// container of fakes holding the seeded sample nights at a fixed date, and
/// one picture per brand.
///
/// Re-record with `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=all` in the
/// environment of `scripts/run-tests.sh hosted`; a missing reference is
/// recorded (and the test fails once).
@MainActor
enum ScreenSnapshots {
  /// Thursday 29 October 2026, 18:13 UTC: the nights end the evening before.
  nonisolated static let today = Date(timeIntervalSinceReferenceDate: 815_000_000)

  static var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = utc
    return calendar
  }

  static let nights = SampleNights.make(count: 14, before: today, calendar: calendar)

  /// The brand's target name ("Nocturne"), naming its pictures.
  static var brandName: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "app"
  }

  /// The running brand over fakes: the real factories, no disk, no device
  /// state (permissions read as not asked, Health as not granted).
  static func container(nights: [Night] = nights) throws -> Container {
    // Dates on screen read the same on every machine and runner.
    NSTimeZone.default = utc
    let brand = try HostedApp.container().brand()
    let repository = FakeSessionRepository(nights)
    let container = Container()
    container.brand.register { brand }
    container.storeOpening.register { StoreOpening(repository: repository, isAvailable: true) }
    container.sessionRepository.register { repository }
    container.sessionFileStore.register { FakeSessionFileStore() }
    container.sleepStageSource.register { FakeSleepStageSource() }
    container.checkpointStore.register { FakeRecordingCheckpointStore() }
    let preferences = FakePreferencesStore()
    container.preferencesStore.register { preferences }
    let health: (any HealthAccessPort)? = brand.makeHealthAccess() == nil ? nil : FakeHealthAccess(granted: false)
    container.healthAccess.register { health }
    container.makeAudioCapture.register { { FakeAudioCapture() } }
    container.deviceServices.register {
      DeviceServices(keepScreenOn: { _ in }, openSettings: {}, isCharging: { true }, batteryLevel: { nil }, appVersion: { "1.0.0" })
    }
    return container
  }

  /// The screen in a navigation bar as its tab shows it, compared with the
  /// brand's reference picture.
  static func assertMatches(
    _ screen: UIViewController, largeTitle: Bool = true,
    fileID: StaticString = #fileID, filePath: StaticString = #filePath, testName: String = #function,
    line: UInt = #line, column: UInt = #column) async throws
  {
    let theme = try HostedApp.container().brand().configuration.theme
    let navigation = UINavigationController(rootViewController: screen)
    navigation.navigationBar.prefersLargeTitles = largeTitle
    Appearance.apply(theme, to: navigation.navigationBar)
    // On screen in the snapshot window, because the shared content animates
    // in on appear (the score ring takes 0.8 s):
    // the picture is taken once that has settled. A sleep, not XCTest's
    // `.wait`: that blocks the main thread, and the animation stops with it.
    let window = try snapshotWindow()
    window.rootViewController = navigation
    window.isHidden = false
    defer { window.isHidden = true }
    try await Task.sleep(for: .seconds(1.5))
    // Drawn here, as on screen (iOS 26's glass controls included): the
    // library's own window drawing moves the view into the key window and back.
    let picture = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
      window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
    }
    assertSnapshot(
      of: picture, as: .image(perceptualPrecision: 0.98), named: brandName,
      fileID: fileID, file: filePath, testName: testName, line: line, column: column)
  }

  /// One window for every picture (an iPhone 13's size, dark), kept for the
  /// whole run: UIKit finishes a screen's disappearance after it is hidden,
  /// and a window released by then crashes the app.
  private static var window: UIWindow?

  private static func snapshotWindow() throws -> UIWindow {
    if let window { return window }
    let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    window.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
    window.overrideUserInterfaceStyle = .dark
    Self.window = window
    return window
  }

  /// Returns once `condition` holds, woken by Observation (no polling).
  static func until(_ condition: @escaping @MainActor () -> Bool) async {
    while !condition() {
      let (changed, continuation) = AsyncStream<Void>.makeStream()
      withObservationTracking { _ = condition() } onChange: {
        continuation.yield()
        continuation.finish()
      }
      if condition() { return }
      for await _ in changed {}
    }
  }

  private static let utc = TimeZone.gmt
}
