import XCTest
@testable import PuzzleGameCore

final class BoardShadowDepthPresetTests: XCTestCase {
    func testSnapshotBlurGuardsAndStatusLabels() {
        let defaultSnapshot = BoardShadowDepthPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.depth, .shallow)
        XCTAssertEqual(defaultSnapshot.effectiveBlur(), 4.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBlur(isDarkMode: true), 2.6, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveBlur(isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Shallow (dark-soft, power-flat)")

        let offSnapshot = BoardShadowDepthPresetSnapshot(
            depth: .off,
            softenInDarkMode: true,
            flattenInLowPowerMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveBlur(), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let deepPlain = BoardShadowDepthPresetSnapshot(
            depth: .deep,
            softenInDarkMode: false,
            flattenInLowPowerMode: false
        )
        XCTAssertEqual(deepPlain.effectiveBlur(isDarkMode: true, isLowPowerMode: true), 14.0, accuracy: 0.0001)
        XCTAssertEqual(deepPlain.statusLabel, "Deep")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardShadowDepthPresetController()
        XCTAssertFalse(controller.selectDepth(.shallow))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertFalse(controller.setFlattenInLowPowerMode(true))

        XCTAssertTrue(controller.selectDepth(.standard))
        XCTAssertTrue(controller.setFlattenInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Standard (dark-soft)")

        XCTAssertTrue(controller.selectDepth(.off))
        XCTAssertFalse(controller.setSoftenInDarkMode(false))
        XCTAssertFalse(controller.setFlattenInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.softenInDarkMode)
        XCTAssertFalse(controller.snapshot.flattenInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardShadowDepthPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_shadow_depth_preset.v1"
        let store = UserDefaultsBoardShadowDepthPresetStore(userDefaults: defaults, key: key)
        let controller = BoardShadowDepthPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectDepth(.deep))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        let reloaded = BoardShadowDepthPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-board-shadow-depth".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardShadowDepthPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectDepth(.off))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(true))
        XCTAssertFalse(corrupted.setFlattenInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardShadowDepthPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardShadowDepthPresetStore {
            func load() throws -> BoardShadowDepthPresetSnapshot {
                BoardShadowDepthPresetSnapshot()
            }
            func save(_ snapshot: BoardShadowDepthPresetSnapshot) throws {
                throw BoardShadowDepthPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardShadowDepthPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectDepth(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardShadowDepthPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardShadowDepthPresetCardView(
            snapshot: BoardShadowDepthPresetSnapshot(depth: .off, softenInDarkMode: true, flattenInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.powerFlatButtonLabel, "Power Flat: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board shadow depth: Off")
        _ = offCard.body

        let softCard = BoardShadowDepthPresetCardView(
            snapshot: BoardShadowDepthPresetSnapshot(depth: .shallow, softenInDarkMode: true, flattenInLowPowerMode: false)
        )
        XCTAssertEqual(softCard.visualState, .soft)
        XCTAssertEqual(softCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(softCard.powerFlatButtonLabel, "Power Flat: Off")
        _ = softCard.body

        var selected: BoardShadowDepthOption?
        let elevatedCard = BoardShadowDepthPresetCardView(
            snapshot: BoardShadowDepthPresetSnapshot(depth: .deep, softenInDarkMode: false, flattenInLowPowerMode: true),
            onSelectDepth: { selected = $0 }
        )
        XCTAssertEqual(elevatedCard.visualState, .elevated)
        elevatedCard.onSelectDepth?(.standard)
        XCTAssertEqual(selected, .standard)
        _ = elevatedCard.body

        var didReset = false
        let banner = BoardShadowDepthPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
