import Foundation

/// A `SpeechEngine` that plays back a fixed script instead of listening: for
/// unit tests, and for UI tests via the `-voiceScript <text>` launch argument
/// (simulators can't run Turkish on-device recognition).
@MainActor
final class ScriptedSpeechEngine: SpeechEngine {
    var availability: SpeechAvailability
    /// Events played after `start()`, one per `interval`.
    var script: [SpeechEvent]
    var interval: Duration
    /// Whether the script ends the session itself; otherwise it waits for
    /// `finish()` (the silence timer or a tap), then sends the last transcript as final.
    var endsOnItsOwn: Bool

    private(set) var startCount = 0
    private(set) var finishCount = 0
    private(set) var cancelCount = 0
    private var continuation: AsyncThrowingStream<SpeechEvent, Error>.Continuation?
    private var player: Task<Void, Never>?
    private var lastTranscript = ""

    init(
        availability: SpeechAvailability = .available,
        script: [SpeechEvent] = [],
        interval: Duration = .milliseconds(150),
        endsOnItsOwn: Bool = false
    ) {
        self.availability = availability
        self.script = script
        self.interval = interval
        self.endsOnItsOwn = endsOnItsOwn
    }

    /// A script that says `text` a word piece at a time: "ki", "kita", "kitap".
    static func saying(_ text: String) -> ScriptedSpeechEngine {
        let steps = stride(from: 2, to: text.count, by: 2).map { String(text.prefix($0)) } + [text]
        var script: [SpeechEvent] = []
        for (index, step) in steps.enumerated() {
            script.append(.level(index.isMultiple(of: 2) ? 0.7 : 0.4))
            script.append(.transcript(step, isFinal: false))
        }
        return ScriptedSpeechEngine(script: script)
    }

    func prepare() async -> SpeechAvailability { availability }

    func start() throws -> AsyncThrowingStream<SpeechEvent, Error> {
        startCount += 1
        let (stream, continuation) = AsyncThrowingStream.makeStream(of: SpeechEvent.self)
        self.continuation = continuation
        lastTranscript = ""
        let script = script
        let interval = interval
        let endsOnItsOwn = endsOnItsOwn
        player = Task { [weak self] in
            for event in script {
                try? await Task.sleep(for: interval)
                guard !Task.isCancelled else { return }
                if case .transcript(let text, _) = event { self?.lastTranscript = text }
                continuation.yield(event)
            }
            if endsOnItsOwn { continuation.finish() }
        }
        return stream
    }

    func finish() {
        finishCount += 1
        player?.cancel()
        if !lastTranscript.isEmpty {
            continuation?.yield(.transcript(lastTranscript, isFinal: true))
        }
        continuation?.finish()
    }

    func cancel() {
        cancelCount += 1
        player?.cancel()
        continuation?.finish()
        continuation = nil
    }
}

extension VoiceSearchModel {
    /// The app's voice search: on-device recognition, or in Debug builds a
    /// scripted one when launched with `-voiceScript <text>`.
    static func forApp() -> VoiceSearchModel {
        #if DEBUG
        if let text = UserDefaults.standard.string(forKey: "voiceScript") {
            return VoiceSearchModel(engine: ScriptedSpeechEngine.saying(text))
        }
        #endif
        return VoiceSearchModel(engine: OnDeviceSpeechEngine())
    }
}
