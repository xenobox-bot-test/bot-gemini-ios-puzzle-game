import XCTest
@testable import PuzzleGameCore

final class MergeComboBadgeVisualTests: XCTestCase {
    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testComboBadgeMapsEveryTierToExpectedIconAndBorder() {
        let cases: [(Int, MergeComboTier, String, Bool, CGFloat)] = [
            (0, .none, "circle.dashed", false, 0),
            (2, .heating, "bolt.fill", true, 1.5),
            (4, .hot, "flame", true, 1.5),
            (6, .blazing, "flame.fill", true, 1.5),
            (10, .unstoppable, "crown.fill", true, 1.5)
        ]

        for (combo, expectedTier, expectedIcon, expectedActive, expectedBorder) in cases {
            var tracker = MergeComboTracker()
            for _ in 0..<combo {
                tracker.recordMove(didMerge: true)
            }
            let snapshot = tracker.snapshot()
            XCTAssertEqual(snapshot.tier, expectedTier)
            XCTAssertEqual(snapshot.isComboActive, expectedActive)

            let view = MergeComboBadgeView(snapshot: snapshot)
            XCTAssertEqual(view.statusSystemImage, expectedIcon)
            XCTAssertEqual(view.borderWidth, expectedBorder)
        }
    }
    #endif
}
