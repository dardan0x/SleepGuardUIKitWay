import ScreenKit
import SleepCore
import SleepGuardContentKit
import SleepGuardDesignKit
import SwiftUI
import UIKit

/// The Sleep Apnea Signs sheet, drawn from `ApneaSignsViewModel` by the shared
/// `SleepApneaSignsContent` (same as SleepGuard's), with its own header.
public final class ApneaSignsViewController: ScreenController {
  let viewModel: ApneaSignsViewModel

  public init(viewModel: ApneaSignsViewModel, theme: Theme, chrome: ScreenChrome = ScreenChrome()) {
    self.viewModel = viewModel
    super.init(theme: theme, chrome: chrome)
  }

  override public func viewDidLoad() {
    super.viewDidLoad()
    renderTracking { [weak self] in self?.redraw() }
    viewModel.load()
  }

  override public func viewDidDisappear(_ animated: Bool) {
    super.viewDidDisappear(animated)
    viewModel.stopClip()
  }

  private func redraw() {
    let viewModel = viewModel
    let snoring = viewModel.snoring
    render(SleepApneaSignsContent(
      segment: Binding(
        get: { viewModel.showsSnoring ? .snoring : .breathing },
        set: { viewModel.showSnoring($0 == .snoring) }),
      breathing: viewModel.state.content,
      snoring: snoring.state.content,
      usesAppleWatch: Binding(get: { viewModel.usesAppleWatch }, set: { viewModel.useAppleWatch($0) }),
      actions: ApneaSignsActions(
        turnOn: { viewModel.turnOn() }, turnOff: { viewModel.turnOff() }, retry: { viewModel.retry() },
        share: { viewModel.share() }, close: { viewModel.close() },
        snoringTurnOn: { snoring.turnOn() }, snoringTurnOff: { snoring.turnOff() }, snoringRetry: { snoring.load() },
        playClip: { viewModel.toggleClip($0) }),
      pauseClips: viewModel.pauseClips.map { ApneaPauseClip(id: $0.fileName, start: $0.start, duration: $0.duration) },
      playingClip: viewModel.playingClip))
  }
}

/// The report as a PDF file to share: the shared `ApneaSignsPDF`. Here, not in
/// the shell, because the shell doesn't import the content kit.
public enum ApneaSignsExport {
  @MainActor
  public static func write(_ report: ApneaSignsReport, appName: String, to directory: URL) throws -> URL {
    try ApneaSignsPDF.write(report, appName: appName, date: Date(), to: directory)
  }
}

private extension ApneaSignsViewModel.State {
  var content: ApneaSignsState {
    switch self {
    case .off: .off
    case .loading: .loading
    case let .loaded(report): .loaded(report)
    case .failed: .failed
    }
  }
}
