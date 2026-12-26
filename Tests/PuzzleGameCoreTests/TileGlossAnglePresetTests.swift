import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileGlossAnglePresetTests: XCTestCase {
    func testSnapshotOpacityGuardsAndStatusLabels() {
        let defaultSnapshot = TileGlossAnglePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.angle, .diagonalRight)
        XCTAssertTrue(defaultSnapshot.softInDarkMode)
        XCTAssertFalse(defaultSnapshot.highTilesOnly)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.angle.angleDegrees, 45.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: false, isHighValueTile: false), 0.24, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveOpacity(isDarkMode: true, isHighValueTile: false), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Diagonal Right (dark-soft)")

        let none = TileGlossAnglePresetSnapshot(
            angle: .none,
            softInDarkMode: true,
            highTilesOnly: true
        )
        XCTAssertFalse(none.isEnabled)
        XCTAssertEqual(none.effectiveOpacity(isDarkMode: false, isHighValueTile: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let highOnly = TileGlossAnglePresetSnapshot(
            angle: .diagonalLeft,
            softInDarkMode: false,
            highTilesOnly: true
        )
        XCTAssertEqual(highOnly.effectiveOpacity(isDarkMode: true, isHighValueTile: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(highOnly.effectiveOpacity(isDarkMode: true, isHighValueTile: true), 0.24, accuracy: 0.0001)
        XCTAssertEqual(highOnly.statusLabel, "Diagonal Left (high-tiles-only)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileGlossAnglePresetController()
        XCTAssertFalse(controller.selectAngle(.diagonalRight))
        XCTAssertFalse(controller.setSoftInDarkMode(true))
        XCTAssertFalse(controller.setHighTilesOnly(false))

        XCTAssertTrue(controller.selectAngle(.topDown))
        XCTAssertTrue(controller.setHighTilesOnly(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Top Down (dark-soft, high-tiles-only)")

        XCTAssertTrue(controller.selectAngle(.none))
        XCTAssertFalse(controller.setSoftInDarkMode(false))
        XCTAssertFalse(controller.setHighTilesOnly(false))
        XCTAssertTrue(controller.snapshot.softInDarkMode)
        XCTAssertTrue(controller.snapshot.highTilesOnly)

        XCTAssertTrue(controller.selectAngle(.diagonalLeft))
        XCTAssertTrue(controller.setSoftInDarkMode(false))
        XCTAssertFalse(controller.snapshot.softInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileGlossAnglePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_gloss_angle_preset.v1"

        let store = UserDefaultsTileGlossAnglePresetStore(userDefaults: defaults, key: key)
        let controller = TileGlossAnglePresetController(store: store)
        XCTAssertTrue(controller.selectAngle(.diagonalLeft))
        XCTAssertTrue(controller.setSoftInDarkMode(false))

        let reloaded = TileGlossAnglePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.angle, .diagonalLeft)
        XCTAssertFalse(reloaded.snapshot.softInDarkMode)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileGlossAnglePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectAngle(.none))
        XCTAssertFalse(corrupted.setSoftInDarkMode(true))
        XCTAssertFalse(corrupted.setHighTilesOnly(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileGlossAnglePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileGlossAnglePresetStore: TileGlossAnglePresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileGlossAnglePresetSnapshot()

            func load() throws -> TileGlossAnglePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileGlossAnglePresetSnapshot) throws {
                throw TileGlossAnglePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileGlossAnglePresetStore()
        let controller = TileGlossAnglePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectAngle(.topDown))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileGlossAnglePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = TileGlossAnglePresetCardView(
            snapshot: TileGlossAnglePresetSnapshot(angle: .none, softInDarkMode: true, highTilesOnly: true)
        )
        XCTAssertEqual(noneCard.visualState, .off)
        XCTAssertEqual(noneCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(noneCard.highTilesButtonLabel, "High Tiles Only: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Tile gloss angle: None")
        _ = noneCard.body

        let verticalCard = TileGlossAnglePresetCardView(
            snapshot: TileGlossAnglePresetSnapshot(angle: .topDown, softInDarkMode: true, highTilesOnly: false)
        )
        XCTAssertEqual(verticalCard.visualState, .vertical)
        XCTAssertEqual(verticalCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(verticalCard.highTilesButtonLabel, "High Tiles Only: Off")
        _ = verticalCard.body

        var selectedAngle: TileGlossAngleOption?
        var toggledDark = false
        var toggledHigh = false
        let diagonalCard = TileGlossAnglePresetCardView(
            snapshot: TileGlossAnglePresetSnapshot(angle: .diagonalLeft, softInDarkMode: true, highTilesOnly: true),
            onSelectAngle: { selectedAngle = $0 },
            onToggleSoftInDarkMode: { toggledDark = true },
            onToggleHighTilesOnly: { toggledHigh = true }
        )
        XCTAssertEqual(diagonalCard.visualState, .diagonal)
        XCTAssertEqual(diagonalCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(diagonalCard.highTilesButtonLabel, "High Tiles Only: On")
        XCTAssertTrue(diagonalCard.accessibilitySummary.contains("Softened in dark mode"))
        XCTAssertTrue(diagonalCard.accessibilitySummary.contains("Applied to high-value tiles only"))
        diagonalCard.onSelectAngle?(.diagonalRight)
        diagonalCard.onToggleSoftInDarkMode?()
        diagonalCard.onToggleHighTilesOnly?()
        XCTAssertEqual(selectedAngle, .diagonalRight)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledHigh)
        _ = diagonalCard.body

        var didReset = false
        let errorBanner = TileGlossAnglePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
