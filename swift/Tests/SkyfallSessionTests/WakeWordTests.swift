import Foundation
import Testing
import SkyfallCore
@testable import SkyfallSession

/// The word that opens a spoken request: what counts as it, what is left
/// when it is taken off, and what the session does with speech that has it,
/// lacks it, or is nothing else.
@Suite struct WakeWordTests {
    // MARK: The word itself

    @Test("A request that opens with the word is heard", arguments: [
        "iris open Notes", "Iris, open Notes.", "IRIS OPEN NOTES", "Iris. Open Notes.",
        "  Iris open Notes", "Iris: open Notes", "Iris... open Notes", "Iris—open Notes",
        "Iris", "Iris.", "Iris?", "\u{201C}Iris, open Notes\u{201D}",
    ])
    func opensWithTheWord(_ said: String) {
        #expect(WakeWord.opens(said))
    }

    @Test("A greeting or a hesitation may come first", arguments: [
        "hey iris, open Notes", "Hey Iris open Notes", "Hey, Iris. Open Notes.", "OK Iris, open Notes",
        "Okay, Iris, open Notes", "Hi Iris open Notes", "Yo Iris, open Notes", "Hello Iris, open Notes",
        "Um, Iris, open Notes", "Uh Iris open Notes", "So, Iris, open Notes", "Alright Iris, open Notes",
        "Okay, hey Iris, open Notes", "Um, hey Iris open Notes", "Oh, Iris, open Notes",
        "Please, Iris, open Notes", "Now Iris, open Notes", "Well, Iris, open Notes",
    ])
    func opensAfterAGreeting(_ said: String) {
        #expect(WakeWord.opens(said))
    }

    @Test("What a recogniser writes instead still counts", arguments: [
        "Iriss, open Notes", "Irys open Notes", "Eyeris, open Notes", "Airis open Notes", "Iris' open Notes",
        "I ris, open Notes", "Eye ris open Notes", "I-ris, open Notes", "Hey Irys, open Notes", "Hey eye ris, open Notes",
    ])
    func opensWhenMisheard(_ said: String) {
        #expect(WakeWord.opens(said))
    }

    @Test("What people also say on its own counts only right after a call", arguments: [
        "Irish", "Iris's", "Iris\u{2019}s", "Irises", "Aris", "I wrist", "Eye wrist",
    ])
    func nearMissNeedsACall(_ said: String) {
        for call in ["Hey", "Hi", "Hello", "Yo", "Okay, hey"] {
            #expect(WakeWord.request(in: "\(call) \(said), open Notes") == "open Notes", "\(call)")
        }
        for other in ["", "So ", "Well, ", "Okay, ", "Hey, so ", "Oh "] {
            #expect(!WakeWord.opens("\(other)\(said) open Notes"), "\(other)")
        }
    }

    @Test("Ordinary sentences with words like it open nothing", arguments: [
        "Irish music is great.", "Irish coffee, please.", "The Irish team won last night.", "Okay, Irish breakfast it is.",
        "So Irish people say that", "Iris's birthday is tomorrow", "Irises are my favourite flowers",
        "An iris is a flower", "The iris of the eye", "I asked Iris to call you", "My friend Iris is here",
        "I wrist watch shop today", "I risk losing it all.", "Hey, I risk losing it all.", "I rest on Sundays",
        "Hey, I was thinking about lunch.", "Hey, Ira is here.", "Hey, the Irish team won",
    ])
    func ordinarySpeechDoesNotOpen(_ said: String) {
        #expect(!WakeWord.opens(said))
    }

    @Test("Every spelling in the list is accepted on its own")
    func everySpelling() {
        for spelling in WakeWord.heard {
            #expect(WakeWord.opens("\(spelling) open Notes"), "\(spelling)")
            #expect(WakeWord.request(in: "Hey \(spelling), open Notes") == "open Notes", "\(spelling)")
        }
        for pair in WakeWord.heardInTwo {
            let spelling = pair.joined(separator: " ")
            #expect(WakeWord.request(in: "\(spelling), open Notes") == "open Notes", "\(spelling)")
        }
        #expect(WakeWord.heard.contains(WakeWord.word))
    }

    @Test("The word later in a sentence opens nothing", arguments: [
        "open Iris", "Open the Iris settings", "I think the iris is part of the eye",
        "Tell Iris to open Notes", "The purple iris", "So the iris does that",
        "Hey there Iris", "Hey you, Iris, open Notes", "Okay so hey Iris open Notes",
        "Can you ask Iris", "open Notes, Iris", "Notes. Iris.", "What is Iris?",
        "I said hey Iris", "My iris hurts", "an iris", "the Iris app",
    ])
    func wordLaterDoesNotOpen(_ said: String) {
        #expect(!WakeWord.opens(said))
        #expect(WakeWord.request(in: said) == nil)
    }

    @Test("Words that only look or sound a little like it open nothing", arguments: [
        "Irishman open Notes", "Iridium open Notes", "Ira open Notes", "Paris, open Notes", "Hey Paris, open Notes",
        "Virus open Notes", "Hey Siri, open Notes", "Iran open Notes", "Irisopen Notes", "Ris open Notes",
        "Text Iris", "Hey Doris, open Notes", "Hey Chris, open Notes", "Ris i open Notes", "Hey wrist, open Notes",
        "Cortex, open Notes", "Hey Cortex, open Notes",
    ])
    func lookAlikesDoNotOpen(_ said: String) {
        #expect(!WakeWord.opens(said))
    }

    @Test("Nothing said opens nothing", arguments: [
        "", " ", "\n", "\t  \n", ".", "...", "?!", "\u{2019}", "' '", "123", "hey", "Hey.", "okay hey",
        "um", "Okay.", "hey hey hey",
    ])
    func emptyDoesNotOpen(_ said: String) {
        #expect(!WakeWord.opens(said))
        #expect(WakeWord.request(in: said) == nil)
    }

    // MARK: The request after it

    @Test("The request is what follows, in the speaker's own words")
    func requestAfterTheWord() {
        #expect(WakeWord.request(in: "Iris, open Notes.") == "open Notes.")
        #expect(WakeWord.request(in: "Hey Iris open Notes") == "open Notes")
        #expect(WakeWord.request(in: "Okay, hey Iris. Type Dear John, hello.") == "Type Dear John, hello.")
        #expect(WakeWord.request(in: "iris   click  Move to Trash  ") == "click  Move to Trash")
        #expect(WakeWord.request(in: "Eye ris, scroll down") == "scroll down")
        #expect(WakeWord.request(in: "Hey Irish, open Safari") == "open Safari")
        #expect(WakeWord.request(in: "Iris, 2 plus 2") == "2 plus 2")
        // The word again is part of the request, not taken off twice.
        #expect(WakeWord.request(in: "Iris, open Iris") == "open Iris")
        #expect(WakeWord.request(in: "Iris, Iris, stop") == "Iris, stop")
    }

    @Test("The word alone leaves an empty request", arguments: [
        "Iris", "Iris.", "iris?", "Hey Iris", "Hey, Iris!", " Okay Iris... ", "Irys.",
    ])
    func wordAlone(_ said: String) {
        #expect(WakeWord.request(in: said) == "")
    }

    // MARK: The gate in the session

    private func makeHarness() throws -> LiveHarness {
        let url = SkyfallCore.repoRoot().appendingPathComponent("tests/fixtures/skyfall_fixture_tree.txt")
        let harness = LiveHarness(tree: url, elements: try parseTreeFile(url), appName: "Skyfall Fixture")
        // The harness's own settings file: hold-to-talk chosen in one test is
        // not written to the test runner's, where every other test reads it.
        harness.driver.voiceSettings = VoiceSettings(defaults: UserDefaults(suiteName: harness.defaultsSuite)!)
        harness.driver.setVoiceActivation(.wakePhrase)
        harness.enableLive()
        return harness
    }

    private func requests(_ harness: LiveHarness) -> [String] {
        harness.collector.all.compactMap { if case let .requestStarted(_, text) = $0 { text } else { nil } }
    }

    private func say(_ text: String, to harness: LiveHarness) {
        harness.driver.processDecodedFinal(text, decodeMs: 0, started: 0)
    }

    @Test("Speech without the word starts nothing", arguments: [
        "Click Search.", "Open Safari", "I told him to click Search in Iris", "Search",
    ])
    func noWordNoRequest(_ said: String) async throws {
        let harness = try makeHarness()
        say(said, to: harness)
        try await Task.sleep(nanoseconds: 150_000_000)
        #expect(requests(harness).isEmpty)
        #expect(!harness.postedAnything())
    }

    @Test("The request starts without the word in it", arguments: [
        "Iris, click Search.", "Hey Iris, click Search.", "Hey Irish, click Search.", "Okay, I ris. click Search.",
    ])
    func wordIsTakenOff(_ said: String) async throws {
        let harness = try makeHarness()
        say(said, to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() != nil }
        #expect(requests(harness) == ["click Search."])
        #expect(harness.collector.all.lastResponse() == .completed)
    }

    @Test("The word alone starts nothing; what is said next is the request")
    func wordThenRequest() async throws {
        let harness = try makeHarness()
        say("Iris.", to: harness)
        try await Task.sleep(nanoseconds: 100_000_000)
        #expect(requests(harness).isEmpty)
        #expect(!harness.session.snapshot.awaitsPhrase)
        say("Click Search.", to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() != nil }
        #expect(requests(harness) == ["Click Search."])
        // Used up: the next request needs the word again.
        say("Click Search.", to: harness)
        try await Task.sleep(nanoseconds: 150_000_000)
        #expect(requests(harness).count == 1)
    }

    @Test("A hesitation after the word alone does not use it up")
    func hesitationKeepsWaiting() async throws {
        let harness = try makeHarness()
        say("Hey Iris", to: harness)
        say("Um.", to: harness)
        say("Click Search.", to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() != nil }
        #expect(requests(harness) == ["Click Search."])
    }

    @Test("The word with only a hesitation after it waits like the word alone", arguments: [
        "Iris, um.", "Hey Iris... uh", "Iris, okay so",
    ])
    func wordAndHesitation(_ said: String) async throws {
        let harness = try makeHarness()
        say(said, to: harness)
        try await Task.sleep(nanoseconds: 100_000_000)
        #expect(requests(harness).isEmpty)
        #expect(!harness.session.snapshot.awaitsPhrase)
        say("Click Search.", to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() != nil }
        #expect(requests(harness) == ["Click Search."])
    }

    @Test("The word alone stops waiting after a while")
    func wordAloneLapses() async throws {
        let harness = try makeHarness()
        harness.driver.wakeWindowMs = 60
        say("Iris", to: harness)
        try await Task.sleep(nanoseconds: 200_000_000)
        say("Click Search.", to: harness)
        try await Task.sleep(nanoseconds: 150_000_000)
        #expect(requests(harness).isEmpty)
    }

    @Test("The word said again while waiting is no request: it keeps waiting", arguments: [
        "Iris.", "Hey Iris", "Iris, um.",
    ])
    func wordAgainKeepsWaiting(_ again: String) async throws {
        let harness = try makeHarness()
        harness.driver.joinWindowMs = 40
        say("Iris.", to: harness)
        say(again, to: harness)
        // Longer than a held fragment waits before it goes through.
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(requests(harness).isEmpty)
        #expect(!harness.postedAnything())
        #expect(!harness.session.snapshot.awaitsPhrase)
        say("Click Search.", to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() != nil }
        #expect(requests(harness) == ["Click Search."])
    }

    // MARK: Hold-to-talk

    @Test("With hold-to-talk the word alone is no request either", arguments: [
        "Iris", "Iris.", "Hey Iris", "Irys?", "Iris, um.", "Hey Iris... uh",
    ])
    func wordAloneWhileHolding(_ said: String) async throws {
        let harness = try makeHarness()
        harness.driver.setVoiceActivation(.holdToTalk)
        harness.driver.joinWindowMs = 40
        say(said, to: harness)
        // Longer than a held fragment waits before it goes through.
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(requests(harness).isEmpty)
        #expect(!harness.postedAnything())
        // What is said on the next press is the request, with no word.
        say("Click Search.", to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() != nil }
        #expect(requests(harness) == ["Click Search."])
        #expect(harness.collector.all.lastResponse() == .completed)
    }

    @Test("With hold-to-talk the word is not needed, and is taken off when said", arguments: [
        "Click Search.", "Iris, click Search.", "Hey Iris, click Search.",
    ])
    func holdToTalkNeedsNoWord(_ said: String) async throws {
        let harness = try makeHarness()
        harness.driver.setVoiceActivation(.holdToTalk)
        say(said, to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() != nil }
        #expect(requests(harness).map { $0.lowercased() } == ["click search."])
        #expect(harness.collector.all.lastResponse() == .completed)
    }

    @Test("The word alone still answers an open question, hold-to-talk or not", arguments: [
        VoiceActivation.wakePhrase, .holdToTalk,
    ])
    func wordAloneToAnOpenRequest(_ activation: VoiceActivation) async throws {
        let harness = try makeHarness()
        harness.driver.setVoiceActivation(activation)
        harness.driver.submitRequest("Click Move to Trash")
        try await harness.collector.waitUntil { events in
            events.contains { if case .confirmRequest = $0 { true } else { false } }
        }
        // Something is open: the word alone is neither dropped as "no word"
        // nor turned into a wait for a new request. It is what was said, to
        // the request that is running, and that one goes on.
        say("Iris.", to: harness)
        try await Task.sleep(nanoseconds: 150_000_000)
        #expect(requests(harness).count == 1)
        #expect(harness.collector.all.lastResponse() == nil)
        say("Iris, stop.", to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() == .cancelled }
        #expect(!harness.postedAnything())
    }

    @Test("Stop needs no word while something runs, and takes one", arguments: [
        "Stop.", "Iris, stop.", "Hey Iris, stop it.", "Stop, Iris.", "Iris, cancel",
    ])
    func stopWhileRunning(_ said: String) async throws {
        let harness = try makeHarness()
        harness.driver.submitRequest("Click Move to Trash")
        try await harness.collector.waitUntil { events in
            events.contains { if case .confirmRequest = $0 { true } else { false } }
        }
        say(said, to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() == .cancelled }
        #expect(requests(harness).count == 1)
        #expect(!harness.postedAnything())
    }

    @Test("An answer to a confirmation may carry the word", arguments: ["Iris, no.", "Hey Iris, don't."])
    func answerWithTheWord(_ said: String) async throws {
        let harness = try makeHarness()
        harness.driver.submitRequest("Click Move to Trash")
        try await harness.collector.waitUntil { events in
            events.contains { if case .confirmRequest = $0 { true } else { false } }
        }
        say(said, to: harness)
        try await harness.collector.waitUntil { $0.lastResponse() == .cancelled }
        #expect(requests(harness).count == 1)
        #expect(!harness.postedAnything())
    }

    @Test("The plan made while speaking is made without the word")
    func speculationWithoutTheWord() throws {
        let harness = try makeHarness()
        harness.driver.speculativeDecide = true
        harness.driver.handleDecodedPartial("Iris", decodeMs: 1, started: 0, settled: true)
        #expect(!harness.driver.isSpeculating)
        harness.driver.handleDecodedPartial("Iris, click Search.", decodeMs: 1, started: 1, settled: true)
        #expect(harness.driver.isSpeculating)
    }

    @Test("Stop phrases with the word around them are stops; the word alone is none")
    func stopPhrases() {
        #expect(RequestGate.isStop("Iris, stop"))
        #expect(RequestGate.isStop("Stop it, Iris."))
        #expect(RequestGate.isStop("Hey Iris, never mind"))
        #expect(!RequestGate.isStop("Iris"))
        #expect(!RequestGate.isStop("Iris, stop the music"))
    }
}
