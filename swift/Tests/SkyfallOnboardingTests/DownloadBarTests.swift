@testable import SkyfallOnboarding
import AppKit
import SwiftUI
import XCTest

@MainActor
final class DownloadBarTests: XCTestCase {
    func testBarFollowsTheLiveDownload() {
        let live = DownloadProgress(
            artifactID: "m", received: 77, total: 100, bytesPerSecond: 1, timeRemaining: 23
        )
        // While downloading the recorded status has no fraction.
        XCTAssertEqual(OnboardingRootView.barFraction(live: live, recorded: nil), 0.77, accuracy: 0.001)
        XCTAssertEqual(OnboardingRootView.barFraction(live: nil, recorded: 0.4), 0.4)
        XCTAssertEqual(OnboardingRootView.barFraction(live: nil, recorded: nil), 0)
    }

    // The download scene (the mascot on its parachute) shows the same
    // download as the footer, not a bar that fills on a timer.

    func testSceneBarFollowsTheOverallDownload() {
        for fraction in [0.0, 0.01, 0.37, 0.5, 0.99, 1.0] {
            XCTAssertEqual(
                OnboardingRootView.sceneProgress(verified: false, busy: true, paused: false, overall: fraction),
                fraction
            )
        }
    }

    func testSceneBarIsFullOnceEverythingIsInstalled() {
        // Installed wins over every other state, also over a stale fraction.
        for busy in [false, true] {
            for paused in [false, true] {
                for overall in [0.0, 0.4, 1.0] {
                    XCTAssertEqual(
                        OnboardingRootView.sceneProgress(
                            verified: true, busy: busy, paused: paused, overall: overall
                        ),
                        1
                    )
                }
            }
        }
    }

    func testSceneIdlesOnlyWhenNothingIsDownloading() {
        // Nothing started: no progress to claim.
        XCTAssertNil(OnboardingRootView.sceneProgress(verified: false, busy: false, paused: false, overall: 0))
        // Not busy and not paused: a leftover fraction is not a download.
        XCTAssertNil(OnboardingRootView.sceneProgress(verified: false, busy: false, paused: false, overall: 0.6))
        // Paused before anything arrived (or after a relaunch, with no live count).
        XCTAssertNil(OnboardingRootView.sceneProgress(verified: false, busy: false, paused: true, overall: 0))
        // Paused part-way: the bar stays where it stopped.
        XCTAssertEqual(
            OnboardingRootView.sceneProgress(verified: false, busy: false, paused: true, overall: 0.6), 0.6
        )
        // Downloading, nothing received yet: an empty bar, not the idle loop.
        XCTAssertEqual(
            OnboardingRootView.sceneProgress(verified: false, busy: true, paused: false, overall: 0), 0
        )
    }

    func testSceneBarStaysInsideItsTrack() {
        XCTAssertEqual(OnboardingRootView.sceneProgress(verified: false, busy: true, paused: false, overall: 1.4), 1)
        XCTAssertEqual(OnboardingRootView.sceneProgress(verified: false, busy: true, paused: false, overall: -0.2), 0)
        XCTAssertEqual(OnboardingRootView.sceneProgress(verified: false, busy: true, paused: false, overall: .nan), 0)
        XCTAssertEqual(MascotScene.barFill(1.4), 1)
        XCTAssertEqual(MascotScene.barFill(-3), 0)
        XCTAssertEqual(MascotScene.barFill(.infinity), 0)
        XCTAssertEqual(MascotScene.barFill(0.25), 0.25)
        XCTAssertLessThan(MascotScene.idleGlintWidth, 0.5)
    }

    /// The bar has to be on the picture. It was not: the scene's stack grew
    /// to its tallest child and the bar sat below the bottom edge.
    func testSceneBarIsDrawnInsideTheScene() throws {
        let width = 500
        // The bar: 5 points high, 12 above the bottom, 24 in from each side.
        let barY = MascotScene.height - 12 - 3
        func brightness(_ progress: Double?, x: Int) throws -> Int {
            let scene = MascotScene(act: .parachute, progress: progress).frame(width: CGFloat(width))
            // The bar does not move with the clock; only what is around it does.
            let renderer = ImageRenderer(content: scene)
            renderer.scale = 1
            let image = try XCTUnwrap(renderer.cgImage)
            XCTAssertEqual(image.height, MascotScene.height)
            let pixel = try XCTUnwrap(NSBitmapImageRep(cgImage: image).colorAt(x: x, y: barY))
            return Int(max(pixel.redComponent, pixel.greenComponent, pixel.blueComponent) * 255)
        }
        // Against the same spot with nothing fetched: the backdrop glows, and
        // how brightly depends on where its lights are at the moment.
        func gain(_ progress: Double, x: Int) throws -> Int {
            try brightness(progress, x: x) - brightness(0, x: x)
        }
        // Full: lit from end to end.
        for x in [40, 250, 460] { XCTAssertGreaterThan(try gain(1, x: x), 60, "full, x \(x)") }
        // 43 %: lit up to there, the empty track after it.
        XCTAssertGreaterThan(try gain(0.43, x: 60), 60)
        XCTAssertGreaterThan(try gain(0.43, x: 200), 60)
        XCTAssertLessThan(abs(try gain(0.43, x: 300)), 30)
        XCTAssertLessThan(abs(try gain(0.43, x: 460)), 30)
    }
}
