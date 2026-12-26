import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardBackdropPatternPresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = BoardBackdropPatternPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.pattern, .dots)
        XCTAssertTrue(defaultSnapshot.hideInLowPowerMode)
        XCTAssertTrue(defaultSnapshot.dimBehindTiles)
        XCTAssertTrue(defaultSnapshot.isVisible)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isLowPowerMode: false, isBehindTile: false), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isLowPowerMode: false, isBehindTile: true), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isLowPowerMode: true, isBehindTile: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Dots (low-power-hide, tile-dim)")

        let none = BoardBackdropPatternPresetSnapshot(
            pattern: .none,
            hideInLowPowerMode: true,
            dimBehindTiles: true
        )
        XCTAssertFalse(none.isVisible)
        XCTAssertEqual(none.effectiveOpacity(isLowPowerMode: false, isBehindTile: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let gridPlain = BoardBackdropPatternPresetSnapshot(
            pattern: .softGrid,
            hideInLowPowerMode: false,
            dimBehindTiles: false
        )
        XCTAssertEqual(gridPlain.effectiveOpacity(isLowPowerMode: true, isBehindTile: true), 0.15, accuracy: 0.0001)
        XCTAssertEqual(gridPlain.statusLabel, "Soft Grid")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardBackdropPatternPresetController()
        XCTAssertFalse(controller.selectPattern(.dots))
        XCTAssertFalse(controller.setHideInLowPowerMode(true))
        XCTAssertFalse(controller.setDimBehindTiles(true))

        XCTAssertTrue(controller.selectPattern(.diagonalLines))
        XCTAssertTrue(controller.setDimBehindTiles(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Diagonal Lines (low-power-hide)")

        XCTAssertTrue(controller.selectPattern(.none))
        XCTAssertFalse(controller.setHideInLowPowerMode(false))
        XCTAssertFalse(controller.setDimBehindTiles(true))
        XCTAssertTrue(controller.snapshot.hideInLowPowerMode)
        XCTAssertFalse(controller.snapshot.dimBehindTiles)

        XCTAssertTrue(controller.selectPattern(.softGrid))
        XCTAssertTrue(controller.setHideInLowPowerMode(false))
        XCTAssertFalse(controller.snapshot.hideInLowPowerMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardBackdropPatternPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_backdrop_pattern_preset.v1"

        let store = UserDefaultsBoardBackdropPatternPresetStore(userDefaults: defaults, key: key)
        let controller = BoardBackdropPatternPresetController(store: store)
        XCTAssertTrue(controller.selectPattern(.softGrid))
        XCTAssertTrue(controller.setHideInLowPowerMode(false))

        let reloaded = BoardBackdropPatternPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.pattern, .softGrid)
        XCTAssertFalse(reloaded.snapshot.hideInLowPowerMode)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardBackdropPatternPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectPattern(.none))
        XCTAssertFalse(corrupted.setHideInLowPowerMode(true))
        XCTAssertFalse(corrupted.setDimBehindTiles(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardBackdropPatternPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardBackdropPatternPresetStore: BoardBackdropPatternPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardBackdropPatternPresetSnapshot()

            func load() throws -> BoardBackdropPatternPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardBackdropPatternPresetSnapshot) throws {
                throw BoardBackdropPatternPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardBackdropPatternPresetStore()
        let controller = BoardBackdropPatternPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectPattern(.diagonalLines))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardBackdropPatternPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = BoardBackdropPatternPresetCardView(
            snapshot: BoardBackdropPatternPresetSnapshot(pattern: .none, hideInLowPowerMode: true, dimBehindTiles: true)
        )
        XCTAssertEqual(noneCard.visualState, .plain)
        XCTAssertEqual(noneCard.lowPowerButtonLabel, "Low-Power Hide: Disabled")
        XCTAssertEqual(noneCard.tileDimButtonLabel, "Dim Behind Tiles: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Board backdrop pattern: None")
        _ = noneCard.body

        let dotsCard = BoardBackdropPatternPresetCardView(
            snapshot: BoardBackdropPatternPresetSnapshot(pattern: .dots, hideInLowPowerMode: true, dimBehindTiles: false)
        )
        XCTAssertEqual(dotsCard.visualState, .textured)
        XCTAssertEqual(dotsCard.lowPowerButtonLabel, "Low-Power Hide: On")
        XCTAssertEqual(dotsCard.tileDimButtonLabel, "Dim Behind Tiles: Off")
        _ = dotsCard.body

        var selectedPattern: BoardBackdropPatternStyle?
        var toggledLowPower = false
        var toggledDim = false
        let gridCard = BoardBackdropPatternPresetCardView(
            snapshot: BoardBackdropPatternPresetSnapshot(pattern: .softGrid, hideInLowPowerMode: true, dimBehindTiles: true),
            onSelectPattern: { selectedPattern = $0 },
            onToggleHideInLowPowerMode: { toggledLowPower = true },
            onToggleDimBehindTiles: { toggledDim = true }
        )
        XCTAssertEqual(gridCard.visualState, .structured)
        XCTAssertEqual(gridCard.lowPowerButtonLabel, "Low-Power Hide: On")
        XCTAssertEqual(gridCard.tileDimButtonLabel, "Dim Behind Tiles: On")
        XCTAssertTrue(gridCard.accessibilitySummary.contains("Hidden in low power mode"))
        XCTAssertTrue(gridCard.accessibilitySummary.contains("Dimmed behind tiles"))
        gridCard.onSelectPattern?(.diagonalLines)
        gridCard.onToggleHideInLowPowerMode?()
        gridCard.onToggleDimBehindTiles?()
        XCTAssertEqual(selectedPattern, .diagonalLines)
        XCTAssertTrue(toggledLowPower)
        XCTAssertTrue(toggledDim)
        _ = gridCard.body

        var didReset = false
        let errorBanner = BoardBackdropPatternPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
