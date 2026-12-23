import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleSettingsShowMoveHintsEdgeCasesTests: XCTestCase {
    func testFileStoreLoadsLegacyJSONAndPersistsDisabledShowMoveHints() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PuzzleSettingsShowMoveHintsEdgeCases-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("settings.json")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        let legacyJSON = """
        {"schemaVersion":1,"settings":{"soundEnabled":true,"hapticsEnabled":false,"reducedMotion":false,"theme":"highContrast"}}
        """
        try Data(legacyJSON.utf8).write(to: fileURL)

        let store = FilePuzzleSettingsStore(fileURL: fileURL)
        let legacyLoaded = try store.load()
        XCTAssertEqual(legacyLoaded?.theme, .highContrast)
        XCTAssertEqual(legacyLoaded?.hapticsEnabled, false)
        XCTAssertEqual(legacyLoaded?.showMoveHints, true)

        var updated = try XCTUnwrap(legacyLoaded)
        updated.toggleMoveHints()
        try store.save(updated)

        let reloaded = try store.load()
        XCTAssertEqual(reloaded?.showMoveHints, false)
        XCTAssertEqual(reloaded, updated)
    }

    func testInvalidShowMoveHintsTypeThrowsCorruptedData() {
        let invalidJSON = """
        {"schemaVersion":1,"settings":{"soundEnabled":true,"hapticsEnabled":true,"reducedMotion":false,"theme":"classic","showMoveHints":"yes"}}
        """
        let store = InMemoryPuzzleSettingsStore()
        store.storeRawData(Data(invalidJSON.utf8))

        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? PuzzleSettingsPersistenceError, .corruptedData)
        }
    }

    func testUnsupportedSchemaVersionThrowsErrorEvenWithShowMoveHints() {
        let futureJSON = """
        {"schemaVersion":99,"settings":{"soundEnabled":true,"hapticsEnabled":true,"reducedMotion":false,"theme":"dark","showMoveHints":false}}
        """
        let store = InMemoryPuzzleSettingsStore()
        store.storeRawData(Data(futureJSON.utf8))

        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? PuzzleSettingsPersistenceError, .unsupportedSchemaVersion(99))
        }
    }

    func testExplicitShowMoveHintsInitAndRoundTrip() throws {
        let settings = PuzzleSettings(
            soundEnabled: false,
            hapticsEnabled: false,
            reducedMotion: true,
            theme: .dark,
            showMoveHints: false
        )
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(PuzzleSettings.self, from: data)
        XCTAssertEqual(decoded, settings)
        XCTAssertFalse(decoded.showMoveHints)
    }
}
