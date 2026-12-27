import XCTest
@testable import PuzzleGameCore

final class TilePaletteContrastPreferencesTests: XCTestCase {
    func testSnapshotClampingAndFiniteContrastOverflow() {
        let clamped = TilePaletteContrastPreferencesSnapshot(
            isEnabled: true,
            profile: .maximum,
            contrastPercent: 250,
            backdropDimPercent: -10,
            thickenTileOutlines: false
        )
        XCTAssertEqual(clamped.contrastPercent, TilePaletteContrastBounds.maxContrastPercent)
        XCTAssertEqual(clamped.backdropDimPercent, TilePaletteContrastBounds.minBackdropDimPercent)
        XCTAssertEqual(clamped.backdropDimOpacity(), 0)
        XCTAssertEqual(clamped.adjustedContrastRatio(baseRatio: .nan), 1.0)
        XCTAssertEqual(clamped.adjustedContrastRatio(baseRatio: .infinity), 1.0)
        XCTAssertEqual(clamped.adjustedContrastRatio(baseRatio: 2.0), 3.75, accuracy: 0.0001)
        XCTAssertEqual(clamped.adjustedContrastRatio(baseRatio: .greatestFiniteMagnitude), .greatestFiniteMagnitude)

        let disabled = TilePaletteContrastPreferencesSnapshot(isEnabled: false, contrastPercent: 140, backdropDimPercent: 30)
        XCTAssertEqual(disabled.adjustedContrastRatio(baseRatio: 4.5), 4.5, accuracy: 0.0001)
        XCTAssertEqual(disabled.backdropDimOpacity(), 0)
    }

    func testCodableRoundTripAndValidationErrors() throws {
        let snapshot = TilePaletteContrastPreferencesSnapshot(
            isEnabled: true,
            profile: .crisp,
            contrastPercent: 130,
            backdropDimPercent: 20,
            thickenTileOutlines: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(TilePaletteContrastPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let invalidContrast = """
        {"isEnabled":true,"profile":"balanced","contrastPercent":80,"backdropDimPercent":10,"thickenTileOutlines":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(TilePaletteContrastPreferencesSnapshot.self, from: invalidContrast))

        let invalidDim = """
        {"isEnabled":true,"profile":"balanced","contrastPercent":115,"backdropDimPercent":80,"thickenTileOutlines":true}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(TilePaletteContrastPreferencesSnapshot.self, from: invalidDim))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "TilePaletteContrastPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsTilePaletteContrastPreferencesStore(userDefaults: defaults, storageKey: "test.contrast")
        XCTAssertEqual(store.load(), .success(nil))

        let custom = TilePaletteContrastPreferencesSnapshot(
            isEnabled: true,
            profile: .maximum,
            contrastPercent: 140,
            backdropDimPercent: 25,
            thickenTileOutlines: true
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(store.load(), .success(custom))

        defaults.set(Data("corrupt".utf8), forKey: "test.contrast")
        XCTAssertEqual(store.load(), .failure(.corruptedData))

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(store.load(), .success(nil))
    }

    @MainActor
    func testControllerNoOpRecoveryAndReset() {
        let store = InMemoryTilePaletteContrastPreferencesStore()
        store.nextLoadError = .corruptedData
        let controller = TilePaletteContrastPreferencesController(store: store)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)

        controller.dismissError()
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setProfile(.balanced))
        XCTAssertEqual(store.saveCount, 0)

        store.nextSaveError = .saveFailed("disk full")
        XCTAssertFalse(controller.setProfile(.crisp))
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.profile, .balanced)

        XCTAssertTrue(controller.setContrastPercent(135))
        XCTAssertNil(controller.error)
        XCTAssertEqual(controller.snapshot.contrastPercent, 135)
        XCTAssertEqual(store.saveCount, 1)

        store.nextClearError = .saveFailed("locked")
        XCTAssertFalse(controller.reset())
        XCTAssertEqual(controller.error, .saveFailed("locked"))

        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
