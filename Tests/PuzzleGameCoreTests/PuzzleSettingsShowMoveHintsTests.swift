import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleSettingsShowMoveHintsTests: XCTestCase {
    func testDefaultValueAndToggleMoveHints() {
        var settings = PuzzleSettings.defaultSettings
        XCTAssertTrue(settings.showMoveHints)

        settings.toggleMoveHints()
        XCTAssertFalse(settings.showMoveHints)

        settings.toggleMoveHints()
        XCTAssertTrue(settings.showMoveHints)
    }

    func testPersistenceRoundTripPreservesShowMoveHintsFalse() throws {
        let store = InMemoryPuzzleSettingsStore()
        var settings = PuzzleSettings.defaultSettings
        settings.toggleMoveHints()
        try store.save(settings)

        let loaded = try store.load()
        XCTAssertEqual(loaded, settings)
        XCTAssertEqual(loaded?.showMoveHints, false)
    }

    func testLegacyPersistedJSONWithoutShowMoveHintsDefaultsToTrue() throws {
        let legacyJSON = """
        {"schemaVersion":1,"settings":{"soundEnabled":false,"hapticsEnabled":true,"reducedMotion":true,"theme":"dark"}}
        """
        let data = Data(legacyJSON.utf8)
        let store = InMemoryPuzzleSettingsStore()
        store.storeRawData(data)

        let loaded = try store.load()
        XCTAssertEqual(loaded?.soundEnabled, false)
        XCTAssertEqual(loaded?.hapticsEnabled, true)
        XCTAssertEqual(loaded?.reducedMotion, true)
        XCTAssertEqual(loaded?.theme, .dark)
        XCTAssertEqual(loaded?.showMoveHints, true)
    }
}
