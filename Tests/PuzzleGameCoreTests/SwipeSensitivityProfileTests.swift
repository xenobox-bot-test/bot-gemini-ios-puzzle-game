import Foundation
import XCTest
@testable import PuzzleGameCore

final class SwipeSensitivityProfileTests: XCTestCase {
    func testPresetsClampingAndTranslationFiltering() {
        let controller = SwipeSensitivityController(store: InMemorySwipeSensitivityStore())
        XCTAssertTrue(controller.snapshot.isDefault)
        XCTAssertFalse(controller.snapshot.acceptsTranslation(dx: 10, dy: 0))
        XCTAssertTrue(controller.snapshot.acceptsTranslation(dx: 24, dy: 0))

        controller.selectPreset(.high)
        XCTAssertEqual(controller.snapshot.minimumDistance, 14.0)
        XCTAssertTrue(controller.snapshot.acceptsTranslation(dx: 14, dy: 0))

        controller.setMinimumDistance(200.0)
        XCTAssertEqual(controller.snapshot.minimumDistance, 80.0)

        controller.setMinimumDistance(1.0)
        XCTAssertEqual(controller.snapshot.minimumDistance, 8.0)

        controller.toggleDiagonalTolerance()
        XCTAssertFalse(controller.snapshot.acceptsTranslation(dx: 20, dy: 18))
        XCTAssertTrue(controller.snapshot.acceptsTranslation(dx: 20, dy: 5))
    }

    func testUserDefaultsPersistenceAndCorruptionRecovery() {
        let suiteName = "SwipeSensitivityProfileTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.swipe_sensitivity.v1"
        let first = SwipeSensitivityController(
            store: UserDefaultsSwipeSensitivityStore(userDefaults: defaults, key: key)
        )
        first.selectPreset(.low)

        let second = SwipeSensitivityController(
            store: UserDefaultsSwipeSensitivityStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(second.snapshot.preset, .low)
        XCTAssertEqual(second.snapshot.minimumDistance, 36.0)

        defaults.set(Data("corrupted".utf8), forKey: key)
        let broken = SwipeSensitivityController(
            store: UserDefaultsSwipeSensitivityStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(broken.lastError, .corruptedData)
        broken.reset()
        XCTAssertNil(broken.lastError)
        XCTAssertTrue(broken.snapshot.isDefault)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class CountingSwipeSensitivityStore: SwipeSensitivityStore {
            var stored: SwipeSensitivitySnapshot?
            var shouldThrowCorrupted = false
            var shouldThrowOnSave = false
            var saveCalls = 0

            func load() throws -> SwipeSensitivitySnapshot? {
                if shouldThrowCorrupted {
                    throw SwipeSensitivityError.corruptedData
                }
                return stored
            }

            func save(_ snapshot: SwipeSensitivitySnapshot) throws {
                saveCalls += 1
                if shouldThrowOnSave {
                    throw SwipeSensitivityError.saveFailed
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                shouldThrowCorrupted = false
                shouldThrowOnSave = false
            }
        }

        let corruptedStore = CountingSwipeSensitivityStore()
        corruptedStore.shouldThrowCorrupted = true
        let corruptedController = SwipeSensitivityController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.selectPreset(.high)
        corruptedController.setMinimumDistance(50.0)
        corruptedController.toggleDiagonalTolerance()
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertTrue(corruptedController.snapshot.isDefault)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        corruptedController.selectPreset(.high)
        XCTAssertEqual(corruptedStore.saveCalls, 1)
        XCTAssertEqual(corruptedController.snapshot.preset, .high)

        let saveFailStore = CountingSwipeSensitivityStore()
        let saveFailController = SwipeSensitivityController(store: saveFailStore)
        saveFailController.selectPreset(.low)
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.shouldThrowOnSave = true
        saveFailController.selectPreset(.high)
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    func testNoOpSelectAndDistanceSkipSaveAndPreserveLastError() {
        final class CountingStore: SwipeSensitivityStore {
            var stored: SwipeSensitivitySnapshot?
            var shouldThrow = false
            var saveCalls = 0

            func load() throws -> SwipeSensitivitySnapshot? {
                stored
            }

            func save(_ snapshot: SwipeSensitivitySnapshot) throws {
                saveCalls += 1
                if shouldThrow {
                    throw SwipeSensitivityError.saveFailed
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                shouldThrow = false
            }
        }

        let store = CountingStore()
        let controller = SwipeSensitivityController(store: store)
        let baseline = controller.snapshot

        store.shouldThrow = true
        controller.selectPreset(.high)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, baseline)
        let savesBeforeNoOp = store.saveCalls

        store.shouldThrow = false
        controller.selectPreset(baseline.preset)
        controller.setMinimumDistance(baseline.minimumDistance)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)

        controller.selectPreset(.low)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp + 1)
        XCTAssertEqual(controller.snapshot.preset, .low)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewSummaryText() {
        let card = SwipeSensitivityCardView(snapshot: SwipeSensitivitySnapshot(preset: .low))
        XCTAssertEqual(card.summaryText, "Swipe: Gentle (36pt)")
    }
    #endif
}
