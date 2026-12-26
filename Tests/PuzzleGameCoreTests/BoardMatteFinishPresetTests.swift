import XCTest
@testable import PuzzleGameCore

final class BoardMatteFinishPresetTests: XCTestCase {
    func testSnapshotGrainOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = BoardMatteFinishPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.level, .smooth)
        XCTAssertEqual(defaultSnapshot.effectiveGrainOpacity(), 0.05, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGrainOpacity(isDarkMode: true), 0.04, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGrainOpacity(isLowPowerMode: true), 0.025, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Smooth (dark-warm, power-safe)")

        let offSnapshot = BoardMatteFinishPresetSnapshot(
            level: .off,
            warmInDarkMode: true,
            reduceInLowPowerMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveGrainOpacity(), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let deepPlain = BoardMatteFinishPresetSnapshot(
            level: .deep,
            warmInDarkMode: false,
            reduceInLowPowerMode: false
        )
        XCTAssertEqual(deepPlain.effectiveGrainOpacity(isDarkMode: true, isLowPowerMode: true), 0.16, accuracy: 0.0001)
        XCTAssertEqual(deepPlain.statusLabel, "Deep")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardMatteFinishPresetController()
        XCTAssertFalse(controller.selectLevel(.smooth))
        XCTAssertFalse(controller.setWarmInDarkMode(true))
        XCTAssertFalse(controller.setReduceInLowPowerMode(true))

        XCTAssertTrue(controller.selectLevel(.velvety))
        XCTAssertTrue(controller.setReduceInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Velvety (dark-warm)")

        XCTAssertTrue(controller.selectLevel(.off))
        XCTAssertFalse(controller.setWarmInDarkMode(false))
        XCTAssertFalse(controller.setReduceInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.warmInDarkMode)
        XCTAssertFalse(controller.snapshot.reduceInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardMatteFinishPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_matte_finish_preset.v1"
        let store = UserDefaultsBoardMatteFinishPresetStore(userDefaults: defaults, key: key)
        let controller = BoardMatteFinishPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectLevel(.deep))
        XCTAssertTrue(controller.setWarmInDarkMode(false))
        let reloaded = BoardMatteFinishPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-board-matte-finish".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardMatteFinishPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectLevel(.off))
        XCTAssertFalse(corrupted.setWarmInDarkMode(true))
        XCTAssertFalse(corrupted.setReduceInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardMatteFinishPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardMatteFinishPresetStore {
            func load() throws -> BoardMatteFinishPresetSnapshot {
                BoardMatteFinishPresetSnapshot()
            }
            func save(_ snapshot: BoardMatteFinishPresetSnapshot) throws {
                throw BoardMatteFinishPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardMatteFinishPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectLevel(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardMatteFinishPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardMatteFinishPresetCardView(
            snapshot: BoardMatteFinishPresetSnapshot(level: .off, warmInDarkMode: true, reduceInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.darkWarmButtonLabel, "Dark Warm: Disabled")
        XCTAssertEqual(offCard.powerSafeButtonLabel, "Power Safe: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board matte finish: Off")
        _ = offCard.body

        let softCard = BoardMatteFinishPresetCardView(
            snapshot: BoardMatteFinishPresetSnapshot(level: .smooth, warmInDarkMode: true, reduceInLowPowerMode: false)
        )
        XCTAssertEqual(softCard.visualState, .soft)
        XCTAssertEqual(softCard.darkWarmButtonLabel, "Dark Warm: On")
        XCTAssertEqual(softCard.powerSafeButtonLabel, "Power Safe: Off")
        _ = softCard.body

        var selected: BoardMatteFinishLevel?
        let denseCard = BoardMatteFinishPresetCardView(
            snapshot: BoardMatteFinishPresetSnapshot(level: .deep, warmInDarkMode: false, reduceInLowPowerMode: true),
            onSelectLevel: { selected = $0 }
        )
        XCTAssertEqual(denseCard.visualState, .dense)
        denseCard.onSelectLevel?(.velvety)
        XCTAssertEqual(selected, .velvety)
        _ = denseCard.body

        var didReset = false
        let banner = BoardMatteFinishPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
