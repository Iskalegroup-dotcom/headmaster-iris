import Foundation
import Testing
import SkyfallCore
@testable import SkyfallSession

// ---------------------------------------------------------------------------
// Voice pipeline — WAV replay through UnifiedVoiceSession for both engines.
// ---------------------------------------------------------------------------

// The voice models and Apple's speech assets are not in the repository, so a
// clean machine such as a CI runner skips these instead of failing.
private let hasParakeet = FileManager.default.fileExists(
    atPath: SkyfallCore.repoRoot().appendingPathComponent("models/voice/sherpa-onnx").path
)
private let onCI = ProcessInfo.processInfo.environment["CI"] != nil
// The recording is not in the repository either (.gitignore: it is made on
// the machine, by `skyfall-voice-bench echo`). Without it there is nothing to
// replay, so the tests skip instead of failing on a missing file.
private let fixtureWavURL = SkyfallCore.repoRoot().appendingPathComponent("bench/voice/echo-reply.wav")
private let hasFixtureWav = FileManager.default.fileExists(atPath: fixtureWavURL.path)
private let noFixtureWav: Comment = "needs the recording bench/voice/echo-reply.wav, which is not in the repository"

@Suite struct VoicePipelineTests {
    private var repoRoot: URL { SkyfallCore.repoRoot() }
    private var fixtureWav: URL { fixtureWavURL }
    private var modelsRoot: URL {
        repoRoot.appendingPathComponent("models")
    }

    @Test(
        "Parakeet replay through the unified voice session returns a transcript",
        .enabled(if: hasParakeet, "needs the voice models in models/voice"),
        .enabled(if: hasFixtureWav, noFixtureWav)
    )
    func parakeetReplay() async throws {
        let driver = RealSession(
            micEnabled: false, modelsRoot: modelsRoot, voiceEngine: .parakeet
        )
        let text = try await driver.voiceCheck(wav: fixtureWav)
        #expect(!text.isEmpty)
    }

    @Test(
        "Apple SpeechAnalyzer replay through the unified voice session returns a transcript",
        .disabled(if: onCI, "CI runners do not have the speech assets"),
        .enabled(if: hasFixtureWav, noFixtureWav)
    )
    func appleReplay() async throws {
        let driver = RealSession(
            micEnabled: false, modelsRoot: modelsRoot, voiceEngine: .appleSpeechAnalyzer
        )
        let text = try await driver.voiceCheck(wav: fixtureWav)
        #expect(!text.isEmpty)
    }
}
