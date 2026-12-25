@testable import SkyfallOnboarding
import XCTest

final class DownloadFooterTests: XCTestCase {
    private func footer(
        busy: Bool = false, checking: Bool = false, verified: Bool = false,
        paused: Bool = false, failure: String? = nil
    ) -> DownloadFooter {
        .make(
            busy: busy, checking: checking, verified: verified, paused: paused,
            failure: failure, remainingBytes: 3_193_123_456
        )
    }

    func testFreshUserCanDownloadAtOnce() {
        XCTAssertEqual(footer(), DownloadFooter(action: .download, enabled: true, hint: "3.2 GB to download"))
    }

    func testRunningPausedAndFailed() {
        XCTAssertEqual(footer(busy: true, paused: true).action, .pause)
        XCTAssertEqual(footer(paused: true).action, .resume)
        let failed = footer(failure: "The server responded with status 503.")
        XCTAssertEqual(failed.action, .retry)
        XCTAssertTrue(failed.enabled)
        XCTAssertEqual(failed.hint, "The server responded with status 503.")
    }

    func testCheckingWaits() {
        XCTAssertFalse(footer(checking: true).enabled)
    }

    func testVerifiedContinues() {
        XCTAssertEqual(footer(verified: true).action, .next)
        XCTAssertTrue(footer(verified: true).enabled)
    }
}
