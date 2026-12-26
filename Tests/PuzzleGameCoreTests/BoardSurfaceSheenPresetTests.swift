import XCTest
@testable import PuzzleGameCore

final class BoardSurfaceSheenPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardSurfaceSheenPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .matte)
        XCTAssertEqual(defaultSnapshot.effectiveSurfaceSheenOpacity(), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSurfaceSheenOpacity(isWarmTheme: true), 0.069, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveSurfaceSheenOpacity(isLowPowerMode: true), 0.033, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Matte (theme-shift, power-dim)")

        let offSnapshot = BoardSurfaceSheenPresetSnapshot(style: .off, shiftWithTheme: true, dimInLowPowerMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveSurfaceSheenOpacity(isWarmTheme: true, isLowPowerMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardSurfaceSheenPresetSnapshot(style: .gloss, shiftWithTheme: false, dimInLowPowerMode: false)
        XCTAssertEqual(maxPlain.effectiveSurfaceSheenOpacity(isWarmTheme: true, isLowPowerMode: true), 0.24, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Gloss")

        let maxScaled = BoardSurfaceSheenPresetSnapshot(style: .gloss, shiftWithTheme: true, dimInLowPowerMode: false)
        let scaledValue = maxScaled.effectiveSurfaceSheenOpacity(isWarmTheme: true)
        XCTAssertEqual(scaledValue, 0.276, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardSurfaceSheenPresetController()
        XCTAssertFalse(controller.selectStyle(.matte))
        XCTAssertFalse(controller.setShiftWithTheme(true))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))

        XCTAssertTrue(controller.selectStyle(.satin))
        XCTAssertTrue(controller.setDimInLowPowerMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Satin (theme-shift)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setShiftWithTheme(false))
        XCTAssertFalse(controller.setDimInLowPowerMode(true))
        XCTAssertTrue(controller.snapshot.shiftWithTheme)
        XCTAssertFalse(controller.snapshot.dimInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardSurfaceSheenPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_surface_sheen_preset.v1"
        let store = UserDefaultsBoardSurfaceSheenPresetStore(userDefaults: defaults, key: key)
        let controller = BoardSurfaceSheenPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.gloss))
        XCTAssertTrue(controller.setShiftWithTheme(false))
        let reloaded = BoardSurfaceSheenPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_surface_sheen_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardSurfaceSheenPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setShiftWithTheme(true))
        XCTAssertFalse(corrupted.setDimInLowPowerMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardSurfaceSheenPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardSurfaceSheenPresetStore {
            func load() throws -> BoardSurfaceSheenPresetSnapshot { BoardSurfaceSheenPresetSnapshot() }
            func save(_ snapshot: BoardSurfaceSheenPresetSnapshot) throws { throw BoardSurfaceSheenPresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardSurfaceSheenPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.gloss))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardSurfaceSheenPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardSurfaceSheenPresetCardView(
            snapshot: BoardSurfaceSheenPresetSnapshot(style: .off, shiftWithTheme: true, dimInLowPowerMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Theme Shift: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Power Dim: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board surface sheen: Off")
        _ = offCard.body

        let lightCard = BoardSurfaceSheenPresetCardView(
            snapshot: BoardSurfaceSheenPresetSnapshot(style: .matte, shiftWithTheme: true, dimInLowPowerMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Theme Shift: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Power Dim: Off")
        _ = lightCard.body

        var selected: BoardSurfaceSheenStyle?
        let pronouncedCard = BoardSurfaceSheenPresetCardView(
            snapshot: BoardSurfaceSheenPresetSnapshot(style: .gloss, shiftWithTheme: false, dimInLowPowerMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.satin)
        XCTAssertEqual(selected, .satin)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardSurfaceSheenPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
