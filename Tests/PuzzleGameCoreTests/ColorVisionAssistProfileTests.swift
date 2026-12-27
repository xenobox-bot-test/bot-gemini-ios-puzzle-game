import XCTest
@testable import PuzzleGameCore

@MainActor
final class ColorVisionAssistProfileTests: XCTestCase {
    func testModesMarkersColorAdaptationAndPersistenceRoundTrip() throws {
        let suiteName = "ColorVisionAssistProfileTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsColorVisionAssistProfileStore(userDefaults: defaults)
        let controller = ColorVisionAssistProfileController(store: store)

        XCTAssertEqual(controller.snapshot.mode, .none)
        XCTAssertNil(controller.snapshot.markerIfEnabled(forTileValue: 2))

        XCTAssertTrue(controller.setMode(.deuteranopia))
        XCTAssertTrue(controller.snapshot.showShapeMarkers)
        XCTAssertEqual(controller.snapshot.markerIfEnabled(forTileValue: 2), .dot)
        XCTAssertEqual(controller.snapshot.markerIfEnabled(forTileValue: 4), .triangle)
        XCTAssertEqual(controller.snapshot.markerIfEnabled(forTileValue: 8), .square)

        XCTAssertTrue(controller.setContrastBoostPercent(20))
        let adapted = controller.snapshot.adaptColor(red: 0.8, green: 0.2, blue: 0.4)
        XCTAssertGreaterThan(adapted.red, 0.5)
        XCTAssertLessThanOrEqual(adapted.red, 1.0)

        let reloaded = ColorVisionAssistProfileController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationAndNoOpSaveGuards() {
        let store = InMemoryColorVisionAssistProfileStore()
        let controller = ColorVisionAssistProfileController(store: store)

        XCTAssertTrue(controller.setMode(.none))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setContrastBoostPercent(-5))
        XCTAssertEqual(controller.lastError, .invalidContrastBoost)
        XCTAssertFalse(controller.setContrastBoostPercent(45))
        XCTAssertEqual(controller.lastError, .invalidContrastBoost)
        XCTAssertFalse(controller.setContrastBoostPercent(12))
        XCTAssertEqual(controller.lastError, .invalidContrastBoost)
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setContrastBoostPercent(15))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setContrastBoostPercent(15))
        XCTAssertEqual(store.saveCallCount, 1)
    }

    func testCorruptedDataBlocksMutationsUntilReset() throws {
        let suiteName = "ColorVisionAssistCorruptedTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.colorVisionAssistProfile.v1"
        defaults.set(Data("corrupt".utf8), forKey: key)

        let store = UserDefaultsColorVisionAssistProfileStore(userDefaults: defaults, key: key)
        let controller = ColorVisionAssistProfileController(store: store)

        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setMode(.protanopia))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setContrastBoostPercent(10))
        XCTAssertEqual(controller.lastError, .corruptedData)

        XCTAssertTrue(controller.reset())
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setMode(.monochromacy))
        let mono = controller.snapshot.adaptColor(red: 0.9, green: 0.1, blue: 0.5)
        XCTAssertEqual(mono.red, mono.green, accuracy: 0.0001)
        XCTAssertEqual(mono.green, mono.blue, accuracy: 0.0001)
    }

    func testUserDefaultsRejectsInvalidContrastBoostStepAsCorrupted() throws {
        let suiteName = "ColorVisionAssistInvalidBoostTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle.colorVisionAssistProfile.v1"
        let invalidSnapshot = ColorVisionAssistProfileSnapshot(
            mode: .tritanopia,
            showShapeMarkers: true,
            contrastBoostPercent: 13
        )
        defaults.set(try JSONEncoder().encode(invalidSnapshot), forKey: key)

        let store = UserDefaultsColorVisionAssistProfileStore(userDefaults: defaults, key: key)
        let controller = ColorVisionAssistProfileController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
    }

    func testAdaptColorGuardsNonFiniteAndMarkerRejectsNonPositiveValues() {
        let snapshot = ColorVisionAssistProfileSnapshot(
            mode: .deuteranopia,
            showShapeMarkers: true,
            contrastBoostPercent: 10
        )

        XCTAssertNil(snapshot.markerIfEnabled(forTileValue: 0))
        XCTAssertNil(snapshot.markerIfEnabled(forTileValue: -2))
        XCTAssertEqual(snapshot.markerIfEnabled(forTileValue: 2), .dot)

        let nonFinite = snapshot.adaptColor(red: .nan, green: .infinity, blue: -.infinity)
        XCTAssertTrue(nonFinite.red.isFinite)
        XCTAssertTrue(nonFinite.green.isFinite)
        XCTAssertTrue(nonFinite.blue.isFinite)
        XCTAssertGreaterThanOrEqual(nonFinite.red, 0)
        XCTAssertLessThanOrEqual(nonFinite.red, 1)
        XCTAssertGreaterThanOrEqual(nonFinite.green, 0)
        XCTAssertLessThanOrEqual(nonFinite.green, 1)
        XCTAssertGreaterThanOrEqual(nonFinite.blue, 0)
        XCTAssertLessThanOrEqual(nonFinite.blue, 1)

        let outOfRange = AdaptedRGBColor(red: -0.5, green: 1.8, blue: .nan)
        XCTAssertEqual(outOfRange.red, 0)
        XCTAssertEqual(outOfRange.green, 1)
        XCTAssertEqual(outOfRange.blue, 0)
    }
}
