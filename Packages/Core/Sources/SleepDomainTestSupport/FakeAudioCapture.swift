import Foundation
import SleepDomain

/// An `AudioCapturePort` a test drives: it sends samples, and checks which
/// clips were started, closed, compressed and discarded.
@MainActor
public final class FakeAudioCapture: AudioCapturePort {
  public enum Call: Equatable {
    case warmUp
    case coolDown
    case start
    case startClip(UUID)
    case closeClip
    case compressClip(String)
    case discardClip
    case savePauseClip
    case pause
    case resume
    case stop
  }

  public private(set) var calls: [Call] = []
  /// The raw audio file the last `start` was asked to keep.
  public private(set) var rawAudioFileName: String?
  /// What the last `start` asked for.
  public private(set) var measuresBreathing = false
  /// Between `pause` and `resume`: a test stops sending samples, as the
  /// microphone would.
  public private(set) var isPaused = false
  public var permission = true
  /// Thrown by the next `start`.
  public var startError: AudioCaptureError?
  /// When false, `compressClip` fails and returns the raw name.
  public var compresses = true
  /// When false, `savePauseClip` saves nothing (the audio isn't held).
  public var savesPauseClips = true
  /// The spans asked for by `savePauseClip`, in order.
  public private(set) var pauseClipRequests: [ClosedRange<Date>] = []
  private var continuation: AsyncStream<CaptureEvent>.Continuation?
  private var openClip: UUID?

  public init() {}

  public func requestPermission() async -> Bool {
    permission
  }

  public func warmUp() throws {
    calls.append(.warmUp)
  }

  public func coolDown() {
    calls.append(.coolDown)
  }

  public func start(rawAudioFileName: String?, measuresBreathing: Bool) throws -> AsyncStream<CaptureEvent> {
    calls.append(.start)
    self.rawAudioFileName = rawAudioFileName
    self.measuresBreathing = measuresBreathing
    if let startError { throw startError }
    let (stream, continuation) = AsyncStream.makeStream(of: CaptureEvent.self)
    self.continuation = continuation
    return stream
  }

  /// Delivers a sample to the stream `start` returned.
  public func send(_ sample: CaptureSample) {
    continuation?.yield(.sample(sample))
  }

  /// The system takes the microphone (a call) at `time`.
  public func interrupt(at time: Date) {
    continuation?.yield(.interrupted(at: time))
  }

  /// The microphone is back at `time`.
  public func resumeAfterInterruption(at time: Date) {
    continuation?.yield(.resumed(at: time))
  }

  public func startClip(id: UUID) throws {
    guard continuation != nil else { throw AudioCaptureError.notListening }
    calls.append(.startClip(id))
    openClip = id
  }

  /// `<id>.caf` for the open clip.
  public func closeClip() -> String? {
    calls.append(.closeClip)
    defer { openClip = nil }
    return openClip.map { "\($0.uuidString).caf" }
  }

  /// `<id>.m4a` for `<id>.caf`.
  public func compressClip(named name: String) async -> String {
    calls.append(.compressClip(name))
    guard compresses else { return name }
    return name.replacingOccurrences(of: ".caf", with: ".m4a")
  }

  public func discardClip() {
    calls.append(.discardClip)
    openClip = nil
  }

  /// `pause-<id>.m4a`.
  public func savePauseClip(from start: Date, to end: Date, id: UUID) async -> String? {
    calls.append(.savePauseClip)
    pauseClipRequests.append(start...end)
    return savesPauseClips ? "pause-\(id.uuidString).m4a" : nil
  }

  public func pause() {
    calls.append(.pause)
    isPaused = true
  }

  public func resume() {
    calls.append(.resume)
    isPaused = false
  }

  public func stop() {
    calls.append(.stop)
    continuation?.finish()
    continuation = nil
  }
}
