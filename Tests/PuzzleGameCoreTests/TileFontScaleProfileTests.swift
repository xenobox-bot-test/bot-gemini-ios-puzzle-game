import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileFontScaleProfileTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.tile.font.scale.profile.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testPresetScalingDigitShrinkingAndPersistence() {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_font_scale_profile.v1"
        let store = UserDefaultsTileFontScaleProfileStore(userDefaults: defaults, key: key)
        let controller = TileFontScaleProfileController(store: store)

        XCTAssertEqual(controller.snapshot.preset, .standard)
        XCTAssertEqual(controller.snapshot.summaryLabel, "Standard · 100%")
        let size2 = controller.snapshot.pointSize(forTileValue: 2, baseSize: 28.0)
        let size2048 = controller.snapshot.pointSize(forTileValue: 2048, baseSize: 28.0)
        let size16384 = controller.snapshot.pointSize(forTileValue: 16384, baseSize: 28.0)
        XCTAssertGreaterThan(size2, size2048)
        XCTAssertGreaterThan(size2048, size16384)

        XCTAssertTrue(controller.selectPreset(.large))
        XCTAssertTrue(controller.setCustomScaleMultiplier(1.2))
        XCTAssertTrue(controller.setUseBoldDigits(false))
        XCTAssertTrue(controller.setAutoShrinkLongDigits(false))
        XCTAssertEqual(controller.snapshot.pointSize(forTileValue: 2048, baseSize: 28.0), 28.0 * 1.15 * 1.2, accuracy: 0.0001)

        let reloaded = TileFontScaleProfileController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, TileFontScaleProfileSnapshot())
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationNoOpSaveAndSaveFailureGuards() {
        let store = CountingTileFontScaleProfileStore()
        let controller = TileFontScaleProfileController(store: store)

        XCTAssertTrue(controller.selectPreset(.standard))
        XCTAssertTrue(controller.setCustomScaleMultiplier(1.0))
        XCTAssertTrue(controller.setUseBoldDigits(true))
        XCTAssertTrue(controller.setAutoShrinkLongDigits(true))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertFalse(controller.setCustomScaleMultiplier(0.5))
        XCTAssertEqual(controller.lastError, .invalidScaleMultiplier)
        XCTAssertFalse(controller.setCustomScaleMultiplier(2.0))
        XCTAssertEqual(controller.lastError, .invalidScaleMultiplier)
        XCTAssertFalse(controller.setCustomScaleMultiplier(.infinity))
        XCTAssertEqual(controller.lastError, .invalidScaleMultiplier)
        XCTAssertEqual(store.saveCallCount, 0)

        store.shouldFailSave = true
        XCTAssertFalse(controller.selectPreset(.compact))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.preset, .standard)
        controller.clearError()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.tile_font_scale_profile.corrupted.v1"
        let store = UserDefaultsTileFontScaleProfileStore(userDefaults: defaults, key: key)

        defaults.set(Data("broken".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? TileFontScaleProfileError, .corruptedData)
        }

        let invalidScale = TileFontScaleProfileSnapshot(customScaleMultiplier: 3.0)
        defaults.set(try! JSONEncoder().encode(invalidScale), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? TileFontScaleProfileError, .corruptedData)
        }

        let counting = CountingTileFontScaleProfileStore()
        counting.shouldFailLoad = true
        let controller = TileFontScaleProfileController(store: counting)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.selectPreset(.accessibility))
        XCTAssertFalse(controller.setCustomScaleMultiplier(1.1))
        XCTAssertFalse(controller.setUseBoldDigits(false))
        XCTAssertFalse(controller.setAutoShrinkLongDigits(false))
        XCTAssertEqual(counting.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.selectPreset(.accessibility))
        XCTAssertEqual(counting.saveCallCount, 1)
    }
}

private final class CountingTileFontScaleProfileStore: TileFontScaleProfileStore {
    var snapshot: TileFontScaleProfileSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> TileFontScaleProfileSnapshot? {
        if shouldFailLoad {
            throw TileFontScaleProfileError.corruptedData
        }
        return snapshot
    }

    func save(_ snapshot: TileFontScaleProfileSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw TileFontScaleProfileError.saveFailed
        }
        self.snapshot = snapshot
    }

    func clear() {
        snapshot = nil
        shouldFailLoad = false
    }
}
