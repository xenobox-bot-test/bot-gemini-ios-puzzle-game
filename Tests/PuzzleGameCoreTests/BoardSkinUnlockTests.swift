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

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() throws {
        let suiteName = "BoardSkinUnlockTests.guards.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.board_skins.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)
        let corruptStore = UserDefaultsBoardSkinUnlockStore(userDefaults: defaults, key: key)
        let corruptController = BoardSkinUnlockController(store: corruptStore)
        XCTAssertEqual(corruptController.lastError, .corruptedData)
        corruptController.clearError()
        XCTAssertEqual(corruptController.lastError, .corruptedData)
        XCTAssertFalse(corruptController.unlockSkin(.midnight))
        XCTAssertFalse(corruptController.selectSkin(.classic))
        XCTAssertEqual(corruptController.lastError, .corruptedData)
        XCTAssertEqual(corruptController.snapshot.unlockedCount, 1)
        XCTAssertEqual(defaults.data(forKey: key), Data("broken".utf8))

        final class FailingSaveStore: BoardSkinUnlockStore {
            enum SimulatedError: Error {
                case diskFull
            }

            var shouldFail = false
            var stored: BoardSkinUnlockSnapshot?

            func load() throws -> BoardSkinUnlockSnapshot? {
                stored
            }

            func save(_ snapshot: BoardSkinUnlockSnapshot) throws {
                if shouldFail {
                    throw SimulatedError.diskFull
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let failingStore = FailingSaveStore()
        let controller = BoardSkinUnlockController(store: failingStore)
        XCTAssertTrue(controller.unlockSkin(.forest))
        XCTAssertEqual(controller.snapshot.unlockedCount, 2)

        failingStore.shouldFail = true
        XCTAssertFalse(controller.unlockSkin(.ocean))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot.unlockedCount, 2)
        XCTAssertFalse(controller.snapshot.isUnlocked(.ocean))
        XCTAssertFalse(controller.selectSkin(.forest))
        XCTAssertEqual(controller.snapshot.selectedSkin, .classic)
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
