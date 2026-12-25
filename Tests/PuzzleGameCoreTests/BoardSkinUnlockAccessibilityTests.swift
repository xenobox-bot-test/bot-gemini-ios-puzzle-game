import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class BoardSkinUnlockAccessibilityTests: XCTestCase {
    func testBoardSkinGalleryVisualAndVoiceOverStates() {
        let starter = BoardSkinGalleryCardView(
            snapshot: BoardSkinUnlockSnapshot(unlockedSkins: [.classic], selectedSkin: .classic)
        )
        XCTAssertEqual(starter.visualState, .starter)
        XCTAssertEqual(starter.accessibilitySummary, "Board skins: Classic selected, 1 of 5 unlocked")
        XCTAssertEqual(starter.accessibilityHint, "Classic skin active. Earn coins to unlock additional skins")

        let collecting = BoardSkinGalleryCardView(
            snapshot: BoardSkinUnlockSnapshot(unlockedSkins: [.classic, .midnight], selectedSkin: .midnight)
        )
        XCTAssertEqual(collecting.visualState, .collecting)
        XCTAssertEqual(collecting.accessibilitySummary, "Board skins: Midnight selected, 2 of 5 unlocked")
        XCTAssertEqual(collecting.accessibilityHint, "Select an unlocked skin or earn coins to unlock more")

        let allUnlocked = BoardSkinGalleryCardView(
            snapshot: BoardSkinUnlockSnapshot(unlockedSkins: BoardSkinID.allCases, selectedSkin: .ocean)
        )
        XCTAssertEqual(allUnlocked.visualState, .allUnlocked)
        XCTAssertEqual(allUnlocked.accessibilitySummary, "Board skins: Ocean selected, 5 of 5 unlocked")
        XCTAssertEqual(allUnlocked.accessibilityHint, "All board skins unlocked. Choose any skin to apply it")
    }

    func testBoardSkinErrorBannerAccessibilitySummary() {
        let banner = BoardSkinUnlockErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Board skins error: \(BoardSkinUnlockError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore board skin settings")
    }
}
#endif
