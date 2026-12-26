import XCTest
@testable import PuzzleGameCore

final class MilestoneCelebrationFocusModeTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSecondaryChromeOpacityMatchesFocusModeForMilestoneBanner() {
        let snapshot = MilestoneCelebrationSnapshot(shownMilestones: [64], activeMilestone: 64)
        let standardView = PuzzleRootView(
            state: PuzzleRootState(),
            focusModeSnapshot: FocusModeSnapshot(preset: .standard),
            milestoneCelebrationSnapshot: snapshot
        )
        XCTAssertEqual(standardView.secondaryChromeOpacity, 1.0, accuracy: 0.001)

        let zenView = PuzzleRootView(
            state: PuzzleRootState(),
            focusModeSnapshot: FocusModeSnapshot(preset: .zen),
            milestoneCelebrationSnapshot: snapshot
        )
        XCTAssertEqual(zenView.secondaryChromeOpacity, 0.8, accuracy: 0.001)

        let errorView = PuzzleRootView(
            state: PuzzleRootState(),
            focusModeSnapshot: FocusModeSnapshot(preset: .competition),
            milestoneCelebrationSnapshot: snapshot,
            milestoneCelebrationError: .corruptedData
        )
        XCTAssertEqual(errorView.secondaryChromeOpacity, 0.8, accuracy: 0.001)
    }

    func testRootViewAppliesDimmingOnlyToCelebrationBannerAndNotErrorBanner() throws {
        let rootViewURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PuzzleGameCore/PuzzleRootView.swift")
        let source = try String(contentsOf: rootViewURL, encoding: .utf8)

        let expectedBannerBlock = [
            "            if let milestoneCelebrationSnapshot {",
            "                MilestoneCelebrationBannerView(",
            "                    snapshot: milestoneCelebrationSnapshot,",
            "                    onDismiss: onDismissMilestoneCelebration",
            "                )",
            "                .opacity(secondaryChromeOpacity)",
            "            }"
        ].joined(separator: "\n")
        XCTAssertTrue(source.contains(expectedBannerBlock))

        let expectedErrorBlock = [
            "            if let milestoneCelebrationError {",
            "                MilestoneCelebrationErrorBannerView(",
            "                    error: milestoneCelebrationError,",
            "                    onReset: onResetMilestoneCelebration",
            "                )",
            "            }"
        ].joined(separator: "\n")
        XCTAssertTrue(source.contains(expectedErrorBlock))
    }
    #endif
}
