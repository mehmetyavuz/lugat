import AVFoundation
import Speech

/// What a listening session reports, in order: levels and growing transcripts,
/// ending with one final transcript (or none if nothing was said).
enum SpeechEvent: Sendable, Equatable {
    /// Input loudness, 0…1, about 20 times a second.
    case level(Float)
    case transcript(String, isFinal: Bool)
}

/// Whether voice search can run, checked (and permissions asked) before each session.
enum SpeechAvailability: Sendable, Equatable {
    case available
    case microphoneDenied
    case speechDenied
    /// No Turkish on-device recognizer: Turkish dictation isn't set up. Voice
    /// search never falls back to server recognition (the app makes no network use).
    case onDeviceUnavailable
}

/// The recognizer behind voice search, a protocol so `VoiceSearchModel` can be
/// tested with a scripted engine.
@MainActor
protocol SpeechEngine: AnyObject {
    func prepare() async -> SpeechAvailability
    /// Starts listening. The stream ends after `finish()` once the final
    /// transcript is in, or right away after `cancel()`.
    func start() throws -> AsyncThrowingStream<SpeechEvent, Error>
    /// Stops the microphone; the final transcript still arrives.
    func finish()
    /// Stops everything and drops the result.
    func cancel()
}

/// Turkish recognition on the device with `SFSpeechRecognizer`.
///
/// iOS 26's `SpeechTranscriber` has no Turkish, and `DictationTranscriber`
/// (which has) needs iOS 26 while the app supports iOS 18, so this uses the
/// older API with `requiresOnDeviceRecognition`: audio never leaves the device.
@MainActor
final class OnDeviceSpeechEngine: SpeechEngine {
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "tr-TR"))
    private var audioEngine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var continuation: AsyncThrowingStream<SpeechEvent, Error>.Continuation?

    func prepare() async -> SpeechAvailability {
        guard let recognizer, recognizer.supportsOnDeviceRecognition else { return .onDeviceUnavailable }
        guard await Self.speechAuthorization() == .authorized else { return .speechDenied }
        guard await AVAudioApplication.requestRecordPermission() else { return .microphoneDenied }
        return recognizer.isAvailable ? .available : .onDeviceUnavailable
    }

    func start() throws -> AsyncThrowingStream<SpeechEvent, Error> {
        cancel()
        guard let recognizer else { throw CocoaError(.featureUnsupported) }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.taskHint = .search
        request.addsPunctuation = false

        let (stream, continuation) = AsyncThrowingStream.makeStream(of: SpeechEvent.self)
        let engine = AVAudioEngine()
        Self.installTap(on: engine.inputNode, feeding: request, levels: continuation)
        engine.prepare()
        do {
            try engine.start()
        } catch {
            engine.inputNode.removeTap(onBus: 0)
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            throw error
        }

        self.audioEngine = engine
        self.request = request
        self.continuation = continuation
        self.task = Self.recognize(request, with: recognizer, into: continuation)
        return stream
    }

    func finish() {
        stopAudio()
        request?.endAudio()
    }

    func cancel() {
        stopAudio()
        task?.cancel()
        task = nil
        request = nil
        continuation?.finish()
        continuation = nil
    }

    private func stopAudio() {
        guard let audioEngine else { return }
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        self.audioEngine = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - Callbacks off the main actor

    // These run on the audio and recognition threads. Built in nonisolated
    // functions so the closures don't inherit main-actor isolation, which
    // Swift 6 would assert on at run time.

    private nonisolated static func speechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { done in
            SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0) }
        }
    }

    private nonisolated static func installTap(
        on input: AVAudioInputNode,
        feeding request: SFSpeechAudioBufferRecognitionRequest,
        levels: AsyncThrowingStream<SpeechEvent, Error>.Continuation
    ) {
        let format = input.outputFormat(forBus: 0)
        // ~2400 frames at 48 kHz: about 20 level updates a second.
        input.installTap(onBus: 0, bufferSize: 2400, format: format) { buffer, _ in
            request.append(buffer)
            levels.yield(.level(Self.level(of: buffer)))
        }
    }

    private nonisolated static func recognize(
        _ request: SFSpeechAudioBufferRecognitionRequest,
        with recognizer: SFSpeechRecognizer,
        into events: AsyncThrowingStream<SpeechEvent, Error>.Continuation
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            if let result {
                let text = result.bestTranscription.formattedString
                events.yield(.transcript(text, isFinal: result.isFinal))
                if result.isFinal { events.finish() }
            } else if let error {
                // "No speech detected" ends the session without a transcript.
                events.finish(throwing: Self.isNoSpeech(error) ? nil : error)
            }
        }
    }

    private nonisolated static func isNoSpeech(_ error: Error) -> Bool {
        let error = error as NSError
        return error.domain == "kAFAssistantErrorDomain" && [203, 1110].contains(error.code)
    }

    /// RMS loudness mapped from -50…0 dBFS to 0…1.
    nonisolated static func level(of buffer: AVAudioPCMBuffer) -> Float {
        guard let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return 0 }
        let count = Int(buffer.frameLength)
        var sum: Float = 0
        for i in 0..<count { sum += samples[i] * samples[i] }
        let rms = (sum / Float(count)).squareRoot()
        let decibels = 20 * log10(max(rms, 1e-6))
        return min(max((decibels + 50) / 50, 0), 1)
    }
}
