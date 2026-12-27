import XCTest
@testable import PuzzleGameCore

final class ZirconMoveHintPreferencesTests: XCTestCase {
    func testDefaultValuesClampingAndNegativeZero() {
        let snapshot = ZirconMoveHintPreferencesSnapshot.default
        XCTAssertEqual(snapshot.hintStyle, .arrow)
        XCTAssertEqual(snapshot.revealDelay, 2.0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.arrowOpacity, 0.85, accuracy: 0.0001)
        XCTAssertTrue(snapshot.autoFadeEnabled)

        let zeroed = ZirconMoveHintPreferencesSnapshot(
            hintStyle: .outline,
            revealDelay: -0.0,
            arrowOpacity: -0.0,
            autoFadeEnabled: false
        )
        XCTAssertEqual(zeroed.revealDelay, 0.0, accuracy: 0.0001)
        XCTAssertFalse(zeroed.revealDelay.sign == .minus)
        XCTAssertEqual(zeroed.arrowOpacity, 0.1, accuracy: 0.0001)

        let nonFinite = ZirconMoveHintPreferencesSnapshot(
            hintStyle: .shimmer,
            revealDelay: .nan,
            arrowOpacity: .infinity,
            autoFadeEnabled: true
        )
        XCTAssertEqual(nonFinite.revealDelay, 2.0, accuracy: 0.0001)
        XCTAssertEqual(nonFinite.arrowOpacity, 0.85, accuracy: 0.0001)

        let negInfinity = ZirconMoveHintPreferencesSnapshot(
            hintStyle: .arrow,
            revealDelay: -.infinity,
            arrowOpacity: -.infinity,
            autoFadeEnabled: true
        )
        XCTAssertEqual(negInfinity.revealDelay, 2.0, accuracy: 0.0001)
        XCTAssertEqual(negInfinity.arrowOpacity, 0.85, accuracy: 0.0001)
    }

    func testVisibilityAndEffectiveOpacityGuards() {
        let shimmer = ZirconMoveHintPreferencesSnapshot(
            hintStyle: .shimmer,
            revealDelay: 2.0,
            arrowOpacity: 0.8,
            autoFadeEnabled: true
        )
        XCTAssertFalse(shimmer.shouldShowHint(idleSeconds: 1.5, isReduceMotionActive: false))
        XCTAssertFalse(shimmer.shouldShowHint(idleSeconds: .nan, isReduceMotionActive: false))
        XCTAssertFalse(shimmer.shouldShowHint(idleSeconds: -.infinity, isReduceMotionActive: false))
        XCTAssertFalse(shimmer.shouldShowHint(idleSeconds: -0.0, isReduceMotionActive: false))
        XCTAssertTrue(shimmer.shouldShowHint(idleSeconds: 2.0, isReduceMotionActive: false))
        XCTAssertTrue(shimmer.shouldShowHint(idleSeconds: .infinity, isReduceMotionActive: false))

        XCTAssertEqual(shimmer.effectiveHintOpacity(idleSeconds: 1.0, isReduceMotionActive: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(shimmer.effectiveHintOpacity(idleSeconds: 3.0, isReduceMotionActive: false), 0.88, accuracy: 0.0001)
        XCTAssertEqual(shimmer.effectiveHintOpacity(idleSeconds: 3.0, isReduceMotionActive: true), 0.8, accuracy: 0.0001)
        XCTAssertEqual(shimmer.effectiveHintOpacity(idleSeconds: 15.0, isReduceMotionActive: false), 0.572, accuracy: 0.0001)
        XCTAssertEqual(shimmer.effectiveHintOpacity(idleSeconds: .infinity, isReduceMotionActive: false), 0.572, accuracy: 0.0001)
    }

    func testCodableRoundTripAndValidation() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let original = ZirconMoveHintPreferencesSnapshot(
            hintStyle: .outline,
            revealDelay: 4.5,
            arrowOpacity: 0.7,
            autoFadeEnabled: false
        )
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(ZirconMoveHintPreferencesSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)

        let invalidDelay = Data(#"{"hintStyle":"arrow","revealDelay":15.0,"arrowOpacity":0.8,"autoFadeEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(ZirconMoveHintPreferencesSnapshot.self, from: invalidDelay))

        let invalidOpacity = Data(#"{"hintStyle":"arrow","revealDelay":2.0,"arrowOpacity":0.05,"autoFadeEnabled":true}"#.utf8)
        XCTAssertThrowsError(try decoder.decode(ZirconMoveHintPreferencesSnapshot.self, from: invalidOpacity))
    }

    func testUserDefaultsStorePersistenceAndCorruption() {
        let suiteName = "ZirconMoveHintPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite.")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = UserDefaultsZirconMoveHintPreferencesStore(userDefaults: defaults)
        XCTAssertEqual(try? store.load().get(), .default)

        let custom = ZirconMoveHintPreferencesSnapshot(
            hintStyle: .shimmer,
            revealDelay: 3.5,
            arrowOpacity: 0.95,
            autoFadeEnabled: false
        )
        XCTAssertNoThrow(try store.save(custom).get())
        XCTAssertEqual(try? store.load().get(), custom)

        defaults.set(Data("corrupt".utf8), forKey: UserDefaultsZirconMoveHintPreferencesStore.defaultStorageKey)
        if case .failure(let error) = store.load() {
            XCTAssertEqual(error, .corruptedData)
        } else {
            XCTFail("Expected corruptedData failure.")
        }

        XCTAssertNoThrow(try store.clear().get())
        XCTAssertEqual(try? store.load().get(), .default)
    }

    @MainActor
    func testControllerMutationsErrorHandlingAndReset() {
        let store = InMemoryZirconMoveHintPreferencesStore()
        let controller = ZirconMoveHintPreferencesController(store: store)
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)

        controller.setHintStyle(.outline)
        controller.setRevealDelay(5.0)
        controller.setArrowOpacity(0.6)
        controller.setAutoFadeEnabled(false)

        XCTAssertEqual(controller.snapshot.hintStyle, .outline)
        XCTAssertEqual(controller.snapshot.revealDelay, 5.0, accuracy: 0.0001)
        XCTAssertEqual(controller.snapshot.arrowOpacity, 0.6, accuracy: 0.0001)
        XCTAssertFalse(controller.snapshot.autoFadeEnabled)

        store.setForcedSaveError(.saveFailed("disk full"))
        controller.setArrowOpacity(0.3)
        XCTAssertEqual(controller.error, .saveFailed("disk full"))
        XCTAssertEqual(controller.snapshot.arrowOpacity, 0.6, accuracy: 0.0001)

        controller.dismissError()
        XCTAssertNil(controller.error)

        store.setForcedSaveError(nil)
        controller.reset()
        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertNil(controller.error)
    }
}
