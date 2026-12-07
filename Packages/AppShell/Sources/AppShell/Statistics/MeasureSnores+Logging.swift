import SleepDomain
import SleepLogging

extension MeasureSnoresUseCase {
  /// A failure is only logged: the next run goes on where this one stopped.
  func runLoggingFailure() async {
    do {
      try await self()
    } catch {
      Log.storage.error("Measuring clips failed: \(error.localizedDescription, privacy: .public)")
    }
  }
}
