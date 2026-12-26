import XCTest
@testable import PuzzleGameCore

final class MilestoneCelebrationFocusModeTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSecondaryChromeOpacityMatchesFocusModeForMilestoneBanner() {
        let milestoneStore = InMemoryMilestoneCelebrationStore(
            initialSnapshot: MilestoneCelebrationSnapshot(
                shownMilestones: [64],
                activeMilestone: 64
            )
        )
        let assembly = PuzzleGameAppAssembly(
            milestoneCelebrationStore: milestoneStore,
            generator: SeededGenerator(seed: 9301)
        )

        XCTAssertTrue(assembly.selectFocusModePreset(.standard))
        let standardView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(standardView.secondaryChromeOpacity, 1.0, accuracy: 0.001)
        XCTAssertEqual(standardView.milestoneCelebrationSnapshot?.activeMilestone, 64)
        _ = standardView.body

        XCTAssertTrue(assembly.selectFocusModePreset(.zen))
        let zenView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(zenView.secondaryChromeOpacity, 0.8, accuracy: 0.001)
        _ = zenView.body

        XCTAssertTrue(assembly.selectFocusModePreset(.competition))
        let competitionView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(competitionView.secondaryChromeOpacity, 0.8, accuracy: 0.001)
        _ = competitionView.body
    }
    #endif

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
}
