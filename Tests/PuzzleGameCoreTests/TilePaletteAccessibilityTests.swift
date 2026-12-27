import Foundation
import XCTest
@testable import PuzzleGameCore

final class TilePaletteAccessibilityTests: XCTestCase {
    func testSelectionFlagsAndReset() {
        let controller = TilePaletteAccessibilityController(store: InMemoryTilePaletteAccessibilityStore())
        XCTAssertTrue(controller.snapshot.isDefault)

        controller.selectPaletteMode(.highContrast)
        controller.setUsesBoldLabels(true)
        controller.setReducesMotion(true)
        XCTAssertEqual(controller.snapshot.paletteMode, .highContrast)
        XCTAssertTrue(controller.snapshot.usesBoldLabels)
        XCTAssertTrue(controller.snapshot.reducesMotion)
        XCTAssertFalse(controller.snapshot.isDefault)

        controller.reset()
        XCTAssertTrue(controller.snapshot.isDefault)
        XCTAssertNil(controller.lastError)
    }

    func testUserDefaultsPersistenceAndSchemaRecovery() throws {
        let suiteName = "TilePaletteAccessibilityTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.tile_palette_accessibility.v1"
        let store = UserDefaultsTilePaletteAccessibilityStore(userDefaults: defaults, key: key)
        let first = TilePaletteAccessibilityController(store: store)
        first.selectPaletteMode(.deuteranopia)
        first.setUsesBoldLabels(true)

        let reloaded = TilePaletteAccessibilityController(store: store)
        XCTAssertEqual(reloaded.snapshot.paletteMode, .deuteranopia)
        XCTAssertTrue(reloaded.snapshot.usesBoldLabels)

        let unsupported = TilePaletteAccessibilitySnapshot(schemaVersion: 7, paletteMode: .protanopia)
        defaults.set(try JSONEncoder().encode(unsupported), forKey: key)
        let unsupportedController = TilePaletteAccessibilityController(store: store)
        XCTAssertEqual(unsupportedController.lastError, .unsupportedSchemaVersion(7))

        defaults.set(Data("broken".utf8), forKey: key)
        let brokenController = TilePaletteAccessibilityController(store: store)
        XCTAssertEqual(brokenController.lastError, .corruptedData)

        brokenController.reset()
        XCTAssertNil(brokenController.lastError)
        XCTAssertEqual(brokenController.snapshot.paletteMode, .standard)
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesSnapshot() {
        final class FailingTilePaletteAccessibilityStore: TilePaletteAccessibilityStore {
            var stored: TilePaletteAccessibilitySnapshot?
            var loadError: Error?
            var saveError: Error?
            var saveCalls = 0

            func load() throws -> TilePaletteAccessibilitySnapshot? {
                if let loadError {
                    throw loadError
                }
                return stored
            }

            func save(_ snapshot: TilePaletteAccessibilitySnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                loadError = nil
                saveError = nil
            }
        }

        let corruptedStore = FailingTilePaletteAccessibilityStore()
        corruptedStore.loadError = TilePaletteAccessibilityError.corruptedData
        let corruptedController = TilePaletteAccessibilityController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.clearError()
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.selectPaletteMode(.highContrast)
        corruptedController.setUsesBoldLabels(true)
        corruptedController.setReducesMotion(true)
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertTrue(corruptedController.snapshot.isDefault)
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        corruptedController.selectPaletteMode(.highContrast)
        XCTAssertEqual(corruptedStore.saveCalls, 1)
        XCTAssertEqual(corruptedController.snapshot.paletteMode, .highContrast)

        let saveFailStore = FailingTilePaletteAccessibilityStore()
        let saveFailController = TilePaletteAccessibilityController(store: saveFailStore)
        saveFailController.selectPaletteMode(.deuteranopia)
        let expectedSnapshot = saveFailController.snapshot

        saveFailStore.saveError = NSError(domain: "TilePaletteAccessibilityTests", code: 1)
        saveFailController.setUsesBoldLabels(true)
        XCTAssertEqual(saveFailController.lastError, .corruptedData)
        XCTAssertEqual(saveFailController.snapshot, expectedSnapshot)
    }

    func testNoOpUpdatesSkipSaveAndPreserveLastError() {
        final class CountingTilePaletteAccessibilityStore: TilePaletteAccessibilityStore {
            var stored: TilePaletteAccessibilitySnapshot?
            var saveCalls = 0

            func load() throws -> TilePaletteAccessibilitySnapshot? {
                stored
            }

            func save(_ snapshot: TilePaletteAccessibilitySnapshot) throws {
                saveCalls += 1
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let store = CountingTilePaletteAccessibilityStore()
        let controller = TilePaletteAccessibilityController(store: store)
        controller.selectPaletteMode(.highContrast)
        controller.setUsesBoldLabels(true)
        controller.setReducesMotion(true)
        XCTAssertEqual(store.saveCalls, 3)

        controller.selectPaletteMode(.highContrast)
        controller.setUsesBoldLabels(true)
        controller.setReducesMotion(true)
        XCTAssertEqual(store.saveCalls, 3)

        controller.selectPaletteMode(.deuteranopia)
        XCTAssertEqual(store.saveCalls, 4)
        XCTAssertEqual(controller.snapshot.paletteMode, .deuteranopia)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardSummaryText() {
        let card = TilePaletteAccessibilityCardView(
            snapshot: TilePaletteAccessibilitySnapshot(
                paletteMode: .tritanopia,
                usesBoldLabels: true,
                reducesMotion: true
            )
        )
        XCTAssertEqual(card.summaryText, "Tritanopia · Bold · Reduced Motion")
    }
    #endif
}
