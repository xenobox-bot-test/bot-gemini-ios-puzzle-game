import XCTest
@testable import PuzzleGameCore

final class FocusModeDimmingRemainingCardsTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testRemainingSecondaryCardsRespectFocusModeSecondaryChromeOpacity() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 9101))

        XCTAssertTrue(assembly.selectFocusModePreset(.standard))
        let standardView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(standardView.secondaryChromeOpacity, 1.0, accuracy: 0.001)
        XCTAssertNotNil(standardView.sessionBookmarkSnapshot)
        XCTAssertNotNil(standardView.movePaceSnapshot)
        XCTAssertNotNil(standardView.personalBestArchiveSnapshot)
        XCTAssertNotNil(standardView.warmupDrillSnapshot)
        XCTAssertNotNil(standardView.cornerAnchorSnapshot)
        XCTAssertNotNil(standardView.mergeEfficiencySnapshot)
        XCTAssertNotNil(standardView.tileGoalTargetSnapshot)
        _ = standardView.body

        XCTAssertTrue(assembly.selectFocusModePreset(.zen))
        let zenView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(zenView.secondaryChromeOpacity, 0.8, accuracy: 0.001)
        XCTAssertEqual(zenView.activeStoreErrorCount, 0)
        _ = zenView.body

        XCTAssertTrue(assembly.selectFocusModePreset(.competition))
        let competitionView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(competitionView.secondaryChromeOpacity, 0.8, accuracy: 0.001)
        _ = competitionView.body
    }
    #endif
}
