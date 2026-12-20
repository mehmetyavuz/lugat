import Foundation
import Testing
@testable import LugatApp

struct SpokenQueryTests {
    @Test func lowercasesTheTurkishWayAndDropsPunctuation() {
        #expect(SpokenQuery.normalize("Kitap.") == "kitap")
        #expect(SpokenQuery.normalize("IĞDIR") == "ığdır")
        #expect(SpokenQuery.normalize("İstanbul?") == "istanbul")
    }

    @Test func keepsInnerHyphensAndApostrophesAndCollapsesSpaces() {
        #expect(SpokenQuery.normalize("  ağır   başlı ") == "ağır başlı")
        #expect(SpokenQuery.normalize("Türk-İslam") == "türk-islam")
        #expect(SpokenQuery.normalize("'kitap'") == "kitap")
    }
}

struct ExactHeadwordTests {
    static let index = AutocompleteIndex(words: ["Ankara", "hala", "hâlâ", "kitap", "kitapçı"])

    @Test func matchesIgnoringCaseAndCircumflex() {
        #expect(Self.index.headword(matching: "Kitap") == "kitap")
        #expect(Self.index.headword(matching: "ankara") == "Ankara")
        #expect(Self.index.headword(matching: "halâ") == "hala")
    }

    @Test func prefersTheExactSpelling() {
        #expect(Self.index.headword(matching: "hâlâ") == "hâlâ")
        #expect(Self.index.headword(matching: "hala") == "hala")
    }

    @Test func aPrefixIsNotAMatch() {
        #expect(Self.index.headword(matching: "kita") == nil)
        #expect(Self.index.headword(matching: " ") == nil)
    }

    @Test func findsBundledHeadwords() throws {
        let bundled = try AutocompleteIndex.loadBundled()
        #expect(bundled.headword(matching: "Gönül") == "gönül")
        #expect(bundled.headword(matching: "aciz") != nil)
    }
}

@MainActor
struct VoiceSearchModelTests {
    private func model(
        _ engine: ScriptedSpeechEngine,
        silence: Duration = .milliseconds(150),
        timeLimit: Duration = .seconds(5)
    ) -> VoiceSearchModel {
        VoiceSearchModel(engine: engine, silence: silence, timeLimit: timeLimit, finishGrace: .milliseconds(300))
    }

    @Test func feedsGrowingTranscriptsAndStopsOnSilence() async {
        let engine = ScriptedSpeechEngine.saying("Kitap")
        engine.interval = .milliseconds(20)
        let voice = model(engine)

        var heard: [String] = []
        let result = await voice.listen { heard.append($0) }

        #expect(result == "kitap")
        #expect(heard == ["ki", "kita", "kitap"])
        #expect(engine.finishCount == 1, "the silence timer should stop the microphone")
        #expect(voice.phase == .idle)
        #expect(voice.notice == nil)
        #expect(voice.level == 0)
    }

    @Test func aFinalTranscriptFromTheRecognizerEndsTheSession() async {
        let engine = ScriptedSpeechEngine(
            script: [.transcript("göz", isFinal: false), .transcript("gözlük", isFinal: true)],
            interval: .milliseconds(10),
            endsOnItsOwn: true
        )
        let voice = model(engine, silence: .seconds(5))

        let result = await voice.listen { _ in }

        #expect(result == "gözlük")
        #expect(engine.finishCount == 0)
    }

    @Test func reportsLevelsWhileListening() async {
        let engine = ScriptedSpeechEngine(
            script: [.level(0.6), .transcript("su", isFinal: false), .level(0.3)],
            interval: .milliseconds(40)
        )
        let voice = model(engine)
        var levels: Set<Float> = []
        let session = Task { await voice.listen { _ in } }
        let deadline = ContinuousClock.now + .seconds(3)
        repeat {
            levels.insert(voice.level)
            try? await Task.sleep(for: .milliseconds(5))
        } while voice.phase != .idle && ContinuousClock.now < deadline
        _ = await session.value
        #expect(levels.contains(0.6))
        #expect(voice.level == 0, "the level resets when the session ends")
    }

    @Test(arguments: [
        (SpeechAvailability.microphoneDenied, VoiceSearchModel.Notice.microphoneDenied),
        (.speechDenied, .speechDenied),
        (.onDeviceUnavailable, .onDeviceUnavailable),
    ])
    func explainsWhyItCannotListen(availability: SpeechAvailability, notice: VoiceSearchModel.Notice) async {
        let engine = ScriptedSpeechEngine(availability: availability)
        let voice = model(engine)

        let result = await voice.listen { _ in }

        #expect(result == nil)
        #expect(voice.notice == notice)
        #expect(engine.startCount == 0, "the microphone must not open")
        #expect(voice.phase == .idle)
    }

    @Test func saysWhenNothingWasHeard() async {
        let engine = ScriptedSpeechEngine(script: [.level(0.1), .level(0.05)], interval: .milliseconds(10))
        let voice = model(engine, timeLimit: .milliseconds(200))

        let result = await voice.listen { _ in }

        #expect(result == nil)
        #expect(voice.notice == .nothingHeard)
        #expect(engine.finishCount == 1, "the time limit should stop the microphone")
    }

    @Test func aSecondTapKeepsWhatWasSaidSoFar() async {
        let engine = ScriptedSpeechEngine.saying("kitapçı")
        engine.interval = .milliseconds(60)
        let voice = model(engine, silence: .seconds(5))

        var heard: [String] = []
        let session = Task { await voice.listen { heard.append($0) } }
        while heard.isEmpty { try? await Task.sleep(for: .milliseconds(5)) }
        voice.finish()
        #expect(voice.phase == .finishing)

        let result = await session.value
        #expect(result == "ki")
        #expect(voice.phase == .idle)
    }

    @Test func cancellingDropsTheResult() async {
        let engine = ScriptedSpeechEngine.saying("kitap")
        engine.interval = .milliseconds(40)
        let voice = model(engine, silence: .seconds(5))

        var heard: [String] = []
        let session = Task { await voice.listen { heard.append($0) } }
        while heard.isEmpty { try? await Task.sleep(for: .milliseconds(5)) }
        voice.cancel()

        let result = await session.value
        #expect(result == nil)
        #expect(voice.notice == nil, "a cancelled session shows no notice")
        #expect(engine.cancelCount >= 1)
    }

    @Test func ignoresAStartWhileAlreadyListening() async {
        let engine = ScriptedSpeechEngine.saying("ev")
        engine.interval = .milliseconds(30)
        let voice = model(engine)

        let first = Task { await voice.listen { _ in } }
        while voice.phase != .listening { await Task.yield() }
        let second = await voice.listen { _ in }

        #expect(second == nil)
        #expect(await first.value == "ev")
        #expect(engine.startCount == 1)
    }
}
