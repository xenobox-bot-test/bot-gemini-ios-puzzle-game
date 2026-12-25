import Foundation
import XCTest
@testable import PuzzleGameCore

private final class FailingTileMilestoneStore: TileMilestoneStore {
    var loadError: Error?
    var saveError: Error?
    var stored: TileMilestoneSnapshot?
    var didClear = false

    func load() throws -> TileMilestoneSnapshot? {
        if let loadError {
            throw loadError
        }
        return stored
    }

    func save(_ snapshot: TileMilestoneSnapshot) throws {
        if let saveError {
            throw saveError
        }
        stored = snapshot
    }

    func clear() {
        didClear = true
        stored = nil
    }
}

final class TileMilestoneIntegrationTests: XCTestCase {
    func testControllerLoadsGracefullyOnStoreError() {
        let corruptedStore = FailingTileMilestoneStore()
        corruptedStore.loadError = TileMilestoneStoreError.corruptedData
        let corruptedController = TileMilestoneController(store: corruptedStore)
        XCTAssertEqual(corruptedController.snapshot.reachedCount, 0)
        XCTAssertEqual(corruptedController.lastStoreError, .corruptedData)

        let unsupportedStore = FailingTileMilestoneStore()
        unsupportedStore.loadError = TileMilestoneStoreError.unsupportedSchemaVersion(42)
        let unsupportedController = TileMilestoneController(store: unsupportedStore)
        XCTAssertEqual(unsupportedController.snapshot.reachedCount, 0)
        XCTAssertEqual(unsupportedController.lastStoreError, .unsupportedSchemaVersion(42))
    }

    func testControllerEvaluatesPersistsAndClearsNotice() {
        let store = InMemoryTileMilestoneStore()
        let controller = TileMilestoneController(store: store)
        let reachedAt = Date(timeIntervalSince1970: 1_700_000_000)
        let board = GameBoard(cells: [
            [512, 256, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 4_800)

        let newlyReached = controller.evaluate(board: board, boardSize: .fourByFour, now: reachedAt)
        XCTAssertEqual(newlyReached, [.tile256, .tile512])
        XCTAssertNil(controller.lastStoreError)
        XCTAssertEqual(controller.latestUnlockNotice?.milestone, .tile512)
        XCTAssertEqual(controller.latestUnlockNotice?.title, "Milestone Reached: 512")
        XCTAssertEqual(try? store.load(), controller.snapshot)

        controller.dismissUnlockNotice()
        XCTAssertNil(controller.latestUnlockNotice)

        controller.resetAll()
        XCTAssertEqual(controller.snapshot.reachedCount, 0)
        XCTAssertNil(controller.lastStoreError)
        XCTAssertNil(try? store.load())
    }

    func testControllerCapturesSaveErrorAndRecovers() {
        let store = FailingTileMilestoneStore()
        store.saveError = TileMilestoneStoreError.corruptedData
        let controller = TileMilestoneController(store: store)
        let board = GameBoard(cells: [
            [256, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 2_000)

        _ = controller.evaluate(board: board, boardSize: .fourByFour)
        XCTAssertEqual(controller.lastStoreError, .corruptedData)

        store.saveError = nil
        let higherBoard = GameBoard(cells: [
            [512, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 5_000)
        _ = controller.evaluate(board: higherBoard, boardSize: .fourByFour)
        XCTAssertNil(controller.lastStoreError)
        XCTAssertEqual(store.stored?.reachedCount, 2)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testUnlockBannerAndRootViewIntegrationFlags() {
        let notice = TileMilestoneUnlockNotice(
            milestone: .tile2048,
            reachedAt: Date(timeIntervalSince1970: 1_700_000_000),
            bestScoreAtReach: 24_000,
            boardSize: .fourByFour
        )
        var dismissed = false
        let banner = TileMilestoneUnlockBannerView(notice: notice) {
            dismissed = true
        }
        XCTAssertEqual(banner.dismissButtonAccessibilityLabel, "Dismiss 2048 milestone banner")
        banner.onDismiss?()
        XCTAssertTrue(dismissed)

        let state = PuzzleRootState(
            currentScore: 24_000,
            bestScore: 24_000,
            canUndo: false,
            selectedSize: .fourByFour,
            board: GameBoard(cells: [
                [2048, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 0]
            ], score: 24_000),
            overlayState: .hidden,
            statusAnnouncement: "Won",
            headerAccessibilityLabel: "Header",
            boardAccessibilityLabel: "Board"
        )
        let rootWithout = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in }
        )
        XCTAssertFalse(rootWithout.shouldShowMilestoneSummary)
        XCTAssertFalse(rootWithout.shouldShowMilestoneUnlockNotice)

        var snapshot = TileMilestoneSnapshot()
        snapshot.recordIfReached(highestTile: 2048, score: 24_000, boardSize: .fourByFour)
        let rootWith = PuzzleRootView(
            state: state,
            onUndo: {},
            onReset: {},
            onSelectSize: { _ in },
            milestoneSnapshot: snapshot,
            milestoneUnlockNotice: notice
        )
        XCTAssertTrue(rootWith.shouldShowMilestoneSummary)
        XCTAssertTrue(rootWith.shouldShowMilestoneUnlockNotice)
    }
    #endif
}
