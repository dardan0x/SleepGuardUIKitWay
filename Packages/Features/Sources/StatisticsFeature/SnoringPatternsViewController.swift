import ScreenKit
import SleepGuardContentKit
import SleepGuardDesignKit
import UIKit

/// The Snoring Patterns sheet, drawn from `SnoringPatternsViewModel` by the
/// shared `SnoringPatternsContent` (same as SleepGuard's) with its own close
/// button.
public final class SnoringPatternsViewController: ScreenController {
  let viewModel: SnoringPatternsViewModel

  public init(viewModel: SnoringPatternsViewModel, theme: Theme, chrome: ScreenChrome = ScreenChrome()) {
    self.viewModel = viewModel
    super.init(theme: theme, chrome: chrome)
  }

  override public func viewDidLoad() {
    super.viewDidLoad()
    renderTracking { [weak self] in self?.redraw() }
    viewModel.load()
  }

  private func redraw() {
    let viewModel = viewModel
    render(SnoringPatternsContent(
      state: viewModel.state.content,
      onTurnOn: { viewModel.turnOn() },
      onTurnOff: { viewModel.turnOff() },
      onRetry: { viewModel.load() },
      onClose: { viewModel.close() }))
  }
}

private extension SnoringPatternsViewModel.State {
  var content: SnoringPatternsState {
    switch self {
    case .off: .off
    case .loading: .loading
    case let .loaded(result): .loaded(result)
    case .failed: .failed
    }
  }
}
