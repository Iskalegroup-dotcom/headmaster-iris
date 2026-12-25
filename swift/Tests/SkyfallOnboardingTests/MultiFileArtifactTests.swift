import CryptoKit
import Foundation
import SkyfallOnboarding
import Synchronization
import XCTest

// ---------------------------------------------------------------------------
// An artifact of several files (Parakeet): one row, one total, one progress,
// while each file is fetched, checked, resumed and kept on its own.
// ---------------------------------------------------------------------------

@MainActor
final class MultiFileArtifactTests: XCTestCase {
    private var tmp: URL!
    private var modelsRoot: URL!
    private var defaults: UserDefaults!
    private var suiteName: String!

    private let base = "http://127.0.0.1:1/rev"
    private let small = Data(repeating: 1, count: 1_000)
    private let large = Data(repeating: 2, count: 9_000)

    override func setUp() async throws {
        StubDownloadProtocol.reset()
        tmp = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("skyfall.multi.\(UUID().uuidString)")
        modelsRoot = tmp.appendingPathComponent("models")
        try FileManager.default.createDirectory(at: modelsRoot, withIntermediateDirectories: true)
        suiteName = NSTemporaryDirectory() + "skyfall.multi.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        setenv("SKYFALL_MODEL_PATH", modelsRoot.path, 1)
        StubDownloadProtocol.install(.init(url: "\(base)/small.txt", body: small))
        StubDownloadProtocol.install(.init(url: "\(base)/large.onnx", body: large))
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        unsetenv("SKYFALL_MODEL_PATH")
        try? FileManager.default.removeItem(at: tmp)
    }

    private static func sha(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func subject() throws -> (OnboardingController, ModelPackage, DownloadManager) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubDownloadProtocol.self]
        let manager = DownloadManager(session: URLSession(configuration: configuration))
        let lock = try ModelsLock.parse("""
            [voice]
            id: many
            name: Many
            dest: voice/many
            url: \(base)
            file: small.txt \(Self.sha(small)) \(small.count)
            file: large.onnx \(Self.sha(large)) \(large.count)
            """)
        let controller = try OnboardingController(
            state: OnboardingState(defaults: defaults), lock: lock, manager: manager
        )
        return (controller, try XCTUnwrap(controller.packages.first), manager)
    }

    private var folder: URL { modelsRoot.appendingPathComponent("voice/many") }
    private var staging: URL { tmp.appendingPathComponent("staging/many") }

    private func write(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url)
    }

    private func assertInstalled(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(try? Data(contentsOf: folder.appendingPathComponent("small.txt")), small, file: file, line: line)
        XCTAssertEqual(try? Data(contentsOf: folder.appendingPathComponent("large.onnx")), large, file: file, line: line)
        XCTAssertFalse(FileManager.default.fileExists(atPath: staging.path), file: file, line: line)
    }

    private func requests(_ name: String) -> Int { StubDownloadProtocol.requestCount(for: "\(base)/\(name)") }

    func testDownloadsAsOneWithOneProgress() async throws {
        let (controller, package, manager) = try subject()
        XCTAssertEqual(package.artifacts.count, 1)
        XCTAssertEqual(package.bytes, 10_000)
        XCTAssertEqual(controller.status(of: package), .notInstalled)
        let seen = Mutex<[DownloadProgress]>([])
        manager.onProgress = { @Sendable value in seen.withLock { $0.append(value) } }

        let result = await controller.runDownloads(artifacts: package.artifacts)
        XCTAssertTrue(result.verified)
        assertInstalled()
        XCTAssertEqual(controller.status(of: package), .installed)
        let progress = seen.withLock { $0 }
        XCTAssertEqual(Set(progress.map(\.artifactID)), ["many"])
        XCTAssertEqual(Set(progress.map(\.total)), [10_000])
        XCTAssertEqual(progress.map(\.received), progress.map(\.received).sorted(), "never goes back")
        XCTAssertEqual(progress.last?.received, 10_000)
    }

    /// The files an earlier version unpacked from the archive.
    func testFilesAlreadyThereAreNotDownloadedAgain() async throws {
        try write(small, to: folder.appendingPathComponent("small.txt"))
        try write(large, to: folder.appendingPathComponent("large.onnx"))
        try write(Data("extra".utf8), to: folder.appendingPathComponent("README.md"))
        let (controller, package, _) = try subject()
        XCTAssertEqual(controller.status(of: package), .installed)
        let scan = await controller.checkInstalled(package.artifacts) { _, _ in }
        XCTAssertEqual(scan["many"], true)
        let result = await controller.runDownloads(artifacts: package.artifacts)
        XCTAssertTrue(result.verified)
        XCTAssertEqual(requests("small.txt") + requests("large.onnx"), 0)
    }

    func testOnlyMissingOrDamagedFilesAreDownloaded() async throws {
        try write(large, to: folder.appendingPathComponent("large.onnx"))
        // The right size and the wrong bytes.
        try write(Data(repeating: 9, count: small.count), to: folder.appendingPathComponent("small.txt"))
        let (controller, package, _) = try subject()
        let scan = await controller.checkInstalled(package.artifacts) { _, _ in }
        XCTAssertEqual(scan["many"], false)
        let result = await controller.runDownloads(artifacts: package.artifacts)
        XCTAssertTrue(result.verified)
        assertInstalled()
        XCTAssertEqual(requests("small.txt"), 1)
        XCTAssertEqual(requests("large.onnx"), 0)
    }

    func testPausedDownloadResumesInsideAFile() async throws {
        try write(small, to: staging.appendingPathComponent("small.txt"))
        try write(large.prefix(4_000), to: staging.appendingPathComponent("large.onnx"))
        let (controller, package, _) = try subject()
        XCTAssertEqual(controller.status(of: package), .partial(received: 5_000))
        let result = await controller.runDownloads(artifacts: package.artifacts)
        XCTAssertTrue(result.verified)
        assertInstalled()
        XCTAssertEqual(requests("small.txt"), 0)
        XCTAssertEqual(StubDownloadProtocol.recordedRangeHeaders(for: "\(base)/large.onnx"), ["bytes=4000-"])
    }

    func testPauseBetweenFilesKeepsTheFirst() async throws {
        let (controller, package, manager) = try subject()
        let onPhase = manager.onPhase
        manager.onPhase = { @Sendable [weak manager] in if $0 == .verifying { manager?.pause() } }
        let paused = await controller.runDownloads(artifacts: package.artifacts)
        XCTAssertFalse(paused.verified)
        XCTAssertNil(paused.error)
        XCTAssertEqual(requests("large.onnx"), 0)
        XCTAssertEqual(controller.status(of: package), .partial(received: 1_000))
        manager.onPhase = onPhase
        let resumed = await controller.runDownloads(artifacts: package.artifacts)
        XCTAssertTrue(resumed.verified)
        XCTAssertEqual(requests("small.txt"), 1)
        assertInstalled()
    }

    /// A file changed at its source is refused, and a retry gets only that one.
    func testWrongChecksumIsRefusedAndRetried() async throws {
        StubDownloadProtocol.install(.init(url: "\(base)/large.onnx", body: Data(repeating: 3, count: large.count)))
        let (controller, package, _) = try subject()
        let failed = await controller.runDownloads(artifacts: package.artifacts)
        guard case .checksumMismatch = failed.error as? DownloadManager.ManagerError else {
            return XCTFail("expected a checksum error, got \(String(describing: failed.error))")
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: folder.path), "nothing is installed")
        guard case .failed = controller.status(of: package) else { return XCTFail("expected .failed") }

        StubDownloadProtocol.install(.init(url: "\(base)/large.onnx", body: large))
        let retried = await controller.runDownloads(artifacts: package.artifacts)
        XCTAssertTrue(retried.verified)
        XCTAssertEqual(requests("small.txt"), 1)
        assertInstalled()
    }

    /// A partial of the archive earlier versions downloaded has the same name
    /// in staging as the folder.
    func testLeftoverArchiveInStagingIsReplaced() async throws {
        try write(Data(repeating: 5, count: 300), to: staging)
        let (controller, package, _) = try subject()
        XCTAssertEqual(controller.status(of: package), .notInstalled)
        let result = await controller.runDownloads(artifacts: package.artifacts)
        XCTAssertTrue(result.verified)
        assertInstalled()
    }

    func testRemovesTheFolderAndWhatIsStaged() async throws {
        let (controller, package, _) = try subject()
        _ = await controller.runDownloads(artifacts: package.artifacts)
        try write(small, to: staging.appendingPathComponent("small.txt"))
        try write(Data("vad".utf8), to: modelsRoot.appendingPathComponent("voice/vad.onnx"))
        XCTAssertEqual(controller.remove(package), 11_000)
        XCTAssertFalse(FileManager.default.fileExists(atPath: folder.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: staging.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: modelsRoot.appendingPathComponent("voice/vad.onnx").path))
        XCTAssertEqual(controller.status(of: package), .notInstalled)
    }

    /// Checked for the whole model before the first byte.
    func testSpaceIsCheckedForAllFiles() async throws {
        let (controller, package, manager) = try subject()
        do {
            try await manager.fetch(
                package.artifacts[0], modelsRoot: controller.modelsRoot, space: StubVolumeSpace(free: 10_500)
            )
            XCTFail("expected insufficientSpace")
        } catch let error as DownloadManager.ManagerError {
            XCTAssertEqual(error, .insufficientSpace(free: 10_500, required: 11_000))
        }
        XCTAssertEqual(requests("small.txt"), 0)
    }
}
