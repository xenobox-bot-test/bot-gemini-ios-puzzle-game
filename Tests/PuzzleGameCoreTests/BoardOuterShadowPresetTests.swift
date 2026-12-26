import XCTest
@testable import PuzzleGameCore

final class BoardOuterShadowPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardOuterShadowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveShadowRadius(), 8.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveShadowRadius(isMoving: true), 9.2, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveShadowRadius(isDarkMode: true), 4.8, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (active-lift, dark-soft)")

        let offSnapshot = BoardOuterShadowPresetSnapshot(style: .off, liftOnActiveMove: true, softenInDarkMode: true)
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveShadowRadius(isMoving: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardOuterShadowPresetSnapshot(style: .deep, liftOnActiveMove: false, softenInDarkMode: false)
        XCTAssertEqual(maxPlain.effectiveShadowRadius(isMoving: true, isDarkMode: true), 24.0, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Deep")

        let maxScaled = BoardOuterShadowPresetSnapshot(style: .deep, liftOnActiveMove: true, softenInDarkMode: false)
        let scaledValue = maxScaled.effectiveShadowRadius(isMoving: true)
        XCTAssertEqual(scaledValue, 27.6, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 32.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardOuterShadowPresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setLiftOnActiveMove(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.grounded))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Grounded (active-lift)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setLiftOnActiveMove(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.liftOnActiveMove)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardOuterShadowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_outer_shadow_preset.v1"
        let store = UserDefaultsBoardOuterShadowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardOuterShadowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.deep))
        XCTAssertTrue(controller.setLiftOnActiveMove(false))
        let reloaded = BoardOuterShadowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_outer_shadow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardOuterShadowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setLiftOnActiveMove(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardOuterShadowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardOuterShadowPresetStore {
            func load() throws -> BoardOuterShadowPresetSnapshot { BoardOuterShadowPresetSnapshot() }
            func save(_ snapshot: BoardOuterShadowPresetSnapshot) throws { throw BoardOuterShadowPresetError.saveFailed }
            func clear() {}
        }

        let controller = BoardOuterShadowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardOuterShadowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardOuterShadowPresetCardView(
            snapshot: BoardOuterShadowPresetSnapshot(style: .off, liftOnActiveMove: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Active Lift: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board outer shadow: Off")
        _ = offCard.body

        let lightCard = BoardOuterShadowPresetCardView(
            snapshot: BoardOuterShadowPresetSnapshot(style: .soft, liftOnActiveMove: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Active Lift: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: BoardOuterShadowStyle?
        let pronouncedCard = BoardOuterShadowPresetCardView(
            snapshot: BoardOuterShadowPresetSnapshot(style: .deep, liftOnActiveMove: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.grounded)
        XCTAssertEqual(selected, .grounded)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardOuterShadowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
