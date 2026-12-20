import Foundation
import Observation

/// One voice search at a time: asks for access, listens, feeds the growing
/// transcript to the search field, and stops on silence, on a second tap, or
/// after a time limit.
@MainActor
@Observable
final class VoiceSearchModel {
    enum Phase: Equatable {
        case idle
        /// Checking availability; the system permission prompts may be up.
        case preparing
        case listening
        /// The microphone is off; waiting for the final transcript.
        case finishing
    }

    /// Why the last attempt produced no word, shown under the search line.
    enum Notice: Equatable {
        case microphoneDenied
        case speechDenied
        case onDeviceUnavailable
        case couldNotStart
        case nothingHeard
    }

    private(set) var phase: Phase = .idle
    /// Input loudness, 0…1, while listening.
    private(set) var level: Float = 0
    private(set) var notice: Notice?

    var isActive: Bool { phase != .idle }

    private let engine: any SpeechEngine
    private let silence: Duration
    private let timeLimit: Duration
    private let finishGrace: Duration
    private var stopTask: Task<Void, Never>?
    private var limitTask: Task<Void, Never>?
    private var cancelled = false

    /// - Parameters:
    ///   - silence: how long after the last change in the transcript to stop.
    ///   - timeLimit: the longest a session listens, speech or not.
    ///   - finishGrace: how long to wait for the final transcript after the
    ///     microphone stops before taking what was heard so far.
    init(
        engine: any SpeechEngine,
        silence: Duration = .milliseconds(1200),
        timeLimit: Duration = .seconds(8),
        finishGrace: Duration = .seconds(2)
    ) {
        self.engine = engine
        self.silence = silence
        self.timeLimit = timeLimit
        self.finishGrace = finishGrace
    }

    /// Listens once. Each new transcript, cleaned up for search, goes to
    /// `onTranscript`; returns the final one, or nil if nothing was heard, the
    /// session was cancelled, or voice search isn't available (see `notice`).
    func listen(onTranscript: (String) -> Void) async -> String? {
        guard phase == .idle else { return nil }
        notice = nil
        cancelled = false
        phase = .preparing

        let availability = await engine.prepare()
        guard !cancelled else { return end(nil) }
        switch availability {
        case .available: break
        case .microphoneDenied: notice = .microphoneDenied; return end(nil)
        case .speechDenied: notice = .speechDenied; return end(nil)
        case .onDeviceUnavailable: notice = .onDeviceUnavailable; return end(nil)
        }

        let events: AsyncThrowingStream<SpeechEvent, Error>
        do {
            events = try engine.start()
        } catch {
            notice = .couldNotStart
            return end(nil)
        }
        phase = .listening
        limitTask = after(timeLimit) { $0.finish() }

        var text = ""
        do {
            events: for try await event in events {
                switch event {
                case .level(let value):
                    level = value
                case .transcript(let raw, let isFinal):
                    let spoken = SpokenQuery.normalize(raw)
                    if spoken != text {
                        text = spoken
                        if !spoken.isEmpty { onTranscript(spoken) }
                        // Restart the silence timer; once finishing, the
                        // finish-grace timer runs instead.
                        if phase == .listening {
                            stopTask?.cancel()
                            stopTask = after(silence) { $0.finish() }
                        }
                    }
                    if isFinal { break events }
                }
            }
        } catch {
            // A recognition error keeps whatever was heard before it.
        }

        engine.cancel()
        if cancelled { return end(nil) }
        if text.isEmpty { notice = .nothingHeard }
        return end(text.isEmpty ? nil : text)
    }

    /// Stops listening and keeps what was said (a second tap on the mic).
    func finish() {
        guard phase == .listening else { return }
        phase = .finishing
        level = 0
        stopTask?.cancel()
        engine.finish()
        // If the final transcript never comes, end with what was heard.
        stopTask = after(finishGrace) { $0.engine.cancel() }
    }

    /// Stops and drops the result ("Vazgeç", or typing into the field).
    func cancel() {
        guard phase != .idle else { return }
        cancelled = true
        engine.cancel()
    }

    func dismissNotice() {
        notice = nil
    }

    private func end(_ result: String?) -> String? {
        stopTask?.cancel()
        limitTask?.cancel()
        stopTask = nil
        limitTask = nil
        level = 0
        phase = .idle
        return result
    }

    private func after(_ delay: Duration, _ action: @escaping @MainActor (VoiceSearchModel) -> Void) -> Task<Void, Never> {
        Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, let self else { return }
            action(self)
        }
    }
}

/// Turns a recognizer transcript into a search query.
enum SpokenQuery {
    /// Lowercased the Turkish way, punctuation dropped (hyphens and
    /// apostrophes inside a word kept), spaces collapsed: "Kitap." → "kitap".
    static func normalize(_ transcript: String) -> String {
        let lowered = TurkishText.lower(transcript)
        let cleaned = String(lowered.map { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "'" ? $0 : " " })
        return cleaned
            .split(separator: " ")
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "-'")) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}
