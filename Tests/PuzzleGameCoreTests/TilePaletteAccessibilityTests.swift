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
