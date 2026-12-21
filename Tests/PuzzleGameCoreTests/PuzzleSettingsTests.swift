import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleSettingsTests: XCTestCase {
    func testDefaultSettingsAndToggleMutations() {
        var settings = PuzzleSettings.defaultSettings
        XCTAssertTrue(settings.soundEnabled)
        XCTAssertTrue(settings.hapticsEnabled)
        XCTAssertFalse(settings.reducedMotion)
        XCTAssertEqual(settings.theme, .classic)

        settings.toggleSound()
        settings.toggleHaptics()
        settings.toggleReducedMotion()
        settings.selectTheme(.highContrast)

        XCTAssertFalse(settings.soundEnabled)
        XCTAssertFalse(settings.hapticsEnabled)
        XCTAssertTrue(settings.reducedMotion)
        XCTAssertEqual(settings.theme, .highContrast)
    }

    func testInMemoryStoreRoundTripClearAndValidationErrors() throws {
        let store = InMemoryPuzzleSettingsStore()
        XCTAssertNil(try store.load())

        let settings = PuzzleSettings(soundEnabled: false, hapticsEnabled: true, reducedMotion: true, theme: .dark)
        try store.save(settings)
        XCTAssertEqual(try store.load(), settings)

        try store.clear()
        XCTAssertNil(try store.load())

        store.storeRawData(Data("invalid".utf8))
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? PuzzleSettingsPersistenceError, .corruptedData)
        }

        let future = PersistedPuzzleSettings(schemaVersion: 2, settings: settings)
        store.storeRawData(try JSONEncoder().encode(future))
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? PuzzleSettingsPersistenceError, .unsupportedSchemaVersion(2))
        }
    }

    func testFileStorePersistsAcrossInstancesAndHandlesMissingOrCorruptedFile() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-settings-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("prefs/settings.json")
        let writer = FilePuzzleSettingsStore(fileURL: fileURL)
        XCTAssertNil(try writer.load())

        let settings = PuzzleSettings(soundEnabled: true, hapticsEnabled: false, reducedMotion: true, theme: .highContrast)
        try writer.save(settings)

        let reader = FilePuzzleSettingsStore(fileURL: fileURL)
        XCTAssertEqual(try reader.load(), settings)

        try reader.clear()
        XCTAssertNil(try reader.load())

        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: fileURL)
        XCTAssertThrowsError(try reader.load()) { error in
            XCTAssertEqual(error as? PuzzleSettingsPersistenceError, .corruptedData)
        }
    }

    func testCodableRoundTripPreservesAllThemeCases() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        for theme in PuzzleTheme.allCases {
            let settings = PuzzleSettings(soundEnabled: false, hapticsEnabled: false, reducedMotion: true, theme: theme)
            let decoded = try decoder.decode(PuzzleSettings.self, from: encoder.encode(settings))
            XCTAssertEqual(decoded, settings)
        }
    }
}
