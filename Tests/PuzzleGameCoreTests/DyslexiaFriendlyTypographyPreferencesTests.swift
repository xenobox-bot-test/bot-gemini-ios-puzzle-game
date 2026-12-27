import XCTest
@testable import PuzzleGameCore

final class DyslexiaFriendlyTypographyPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsClampingAndNoOpSaveGuard() {
        let store = InMemoryDyslexiaFriendlyTypographyPreferencesStore()
        let controller = DyslexiaFriendlyTypographyPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertFalse(controller.snapshot.enabled)
        XCTAssertEqual(controller.snapshot.letterSpacingPoints, 0.8, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.lineSpacingMultiplier, 1.25, accuracy: 0.001)
        XCTAssertEqual(controller.snapshot.digitStyle, .tabular)
        XCTAssertTrue(controller.snapshot.boldHUDLabels)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setEnabled(true))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setLetterSpacingPoints(8.0))
        XCTAssertEqual(controller.snapshot.letterSpacingPoints, DyslexiaTypographyBounds.maxLetterSpacing, accuracy: 0.001)
        XCTAssertTrue(controller.setLineSpacingMultiplier(.nan))
        XCTAssertEqual(controller.snapshot.lineSpacingMultiplier, 1.25, accuracy: 0.001)
    }

    func testEffectiveTypographyMetrics() {
        let disabled = DyslexiaFriendlyTypographyPreferencesSnapshot.default
        XCTAssertEqual(disabled.effectiveLetterSpacing(), 0.0, accuracy: 0.001)
        XCTAssertEqual(disabled.effectiveLineSpacing(basePointSize: 16.0), 0.0, accuracy: 0.001)
        XCTAssertEqual(disabled.effectiveDigitStyle(), .standard)

        let active = DyslexiaFriendlyTypographyPreferencesSnapshot(
            enabled: true,
            letterSpacingPoints: 1.4,
            lineSpacingMultiplier: 1.5,
            digitStyle: .slashedZero,
            boldHUDLabels: true
        )
        XCTAssertEqual(active.effectiveLetterSpacing(), 1.4, accuracy: 0.001)
        XCTAssertEqual(active.effectiveLineSpacing(basePointSize: 16.0), 8.0, accuracy: 0.001)
        XCTAssertEqual(active.effectiveLineSpacing(basePointSize: .nan), 0.0, accuracy: 0.001)
        XCTAssertEqual(active.effectiveDigitStyle(), .slashedZero)
    }

    func testUserDefaultsRoundTripAndCorruptedSpacingDecoding() throws {
        let suiteName = "DyslexiaFriendlyTypographyPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "dyslexiaTypography.test"
        let store = UserDefaultsDyslexiaFriendlyTypographyPreferencesStore(userDefaults: defaults, storageKey: key)
        XCTAssertNil(try store.load())

        let expected = DyslexiaFriendlyTypographyPreferencesSnapshot(
            enabled: true,
            letterSpacingPoints: 1.2,
            lineSpacingMultiplier: 1.4,
            digitStyle: .slashedZero,
            boldHUDLabels: false
        )
        try store.save(expected)
        XCTAssertEqual(try store.load(), expected)

        let invalidJSON = """
        {"enabled":true,"letterSpacingPoints":5.5,"lineSpacingMultiplier":1.2,"digitStyle":"tabular","boldHUDLabels":true}
        """.data(using: .utf8)
        defaults.set(invalidJSON, forKey: key)

        XCTAssertThrowsError(try store.load()) { error in
            guard case DyslexiaFriendlyTypographyPreferencesError.corruptedData = error else {
                return XCTFail("Expected corruptedData, got \(error)")
            }
        }
    }

    @MainActor
    func testStoreErrorsAndResetRecovery() {
        let store = InMemoryDyslexiaFriendlyTypographyPreferencesStore()
        store.forcedLoadError = .corruptedData("corrupt")
        let controller = DyslexiaFriendlyTypographyPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.error, .corruptedData("corrupt"))

        store.forcedLoadError = nil
        store.forcedSaveError = .saveFailed("write failed")
        XCTAssertFalse(controller.setDigitStyle(.slashedZero))
        XCTAssertEqual(controller.snapshot.digitStyle, .tabular)
        XCTAssertEqual(controller.error, .saveFailed("write failed"))

        store.forcedSaveError = nil
        XCTAssertTrue(controller.reset())
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
        XCTAssertEqual(store.clearCallCount, 1)
    }
}
