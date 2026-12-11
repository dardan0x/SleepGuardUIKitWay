import SleepDomain
import SleepLogging

extension PrunePauseClipsUseCase {
  /// A failure is only logged: the next launch tries again.
  func runLoggingFailure() async {
    do {
      try await self()
    } catch {
      Log.storage.error("Pruning pause clips failed: \(error.localizedDescription, privacy: .public)")
    }
  }
}
