import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardSkinUnlockTests: XCTestCase {
    func testUnlockAndSelectRules() {
        var snapshot = BoardSkinUnlockSnapshot()
        XCTAssertTrue(snapshot.isUnlocked(.classic))
        XCTAssertEqual(snapshot.selectedSkin, .classic)
        XCTAssertFalse(snapshot.select(.midnight))

        XCTAssertTrue(snapshot.unlock(.midnight))
        XCTAssertFalse(snapshot.unlock(.midnight))
        XCTAssertTrue(snapshot.select(.midnight))
        XCTAssertEqual(snapshot.selectedSkin, .midnight)
        XCTAssertEqual(snapshot.unlockedCount, 2)
    }

    func testUserDefaultsStoreRoundTripAndErrors() throws {
        let suiteName = "BoardSkinUnlockTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.board_skins.v1"
        let store = UserDefaultsBoardSkinUnlockStore(userDefaults: defaults, key: key)
        XCTAssertNil(try store.load())

        var snapshot = BoardSkinUnlockSnapshot()
        snapshot.unlock(.ocean)
        snapshot.select(.ocean)
        try store.save(snapshot)
        XCTAssertEqual(try store.load(), snapshot)

        defaults.set(Data("invalid".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? BoardSkinUnlockError, .corruptedData)
        }

        let future = BoardSkinUnlockSnapshot(schemaVersion: 5)
        try store.save(future)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? BoardSkinUnlockError, .unsupportedSchemaVersion(5))
        }

        store.clear()
        XCTAssertNil(try store.load())
    }

    func testControllerErrorsAndRecovery() {
        let store = InMemoryBoardSkinUnlockStore()
        let controller = BoardSkinUnlockController(store: store)

        XCTAssertFalse(controller.selectSkin(.forest))
        XCTAssertEqual(controller.lastError, .skinNotUnlocked(.forest))

        XCTAssertTrue(controller.unlockSkin(.forest))
        XCTAssertNil(controller.lastError)
        XCTAssertFalse(controller.unlockSkin(.forest))
        XCTAssertEqual(controller.lastError, .skinAlreadyUnlocked(.forest))

        XCTAssertTrue(controller.selectSkin(.forest))
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.selectedSkin, .forest)

        controller.reset()
        XCTAssertEqual(controller.snapshot.selectedSkin, .classic)
        XCTAssertEqual(controller.snapshot.unlockedCount, 1)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBoardSkinGalleryCardProgressText() {
        let snapshot = BoardSkinUnlockSnapshot(unlockedSkins: [.classic, .sunset], selectedSkin: .sunset)
        let card = BoardSkinGalleryCardView(snapshot: snapshot)
        XCTAssertEqual(card.progressText, "2/5 unlocked")
    }
    #endif
}
