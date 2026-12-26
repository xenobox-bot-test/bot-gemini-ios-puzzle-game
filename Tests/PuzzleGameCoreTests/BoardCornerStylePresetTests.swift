import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardCornerStylePresetTests: XCTestCase {
    func testSnapshotRadiusGuardsAndStatusLabels() {
        let defaultSnapshot = BoardCornerStylePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .rounded)
        XCTAssertTrue(defaultSnapshot.continuousCurve)
        XCTAssertFalse(defaultSnapshot.syncWithTileCorners)
        XCTAssertTrue(defaultSnapshot.isRounded)
        XCTAssertEqual(defaultSnapshot.effectiveCornerRadiusPoints, 14.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Rounded (smooth)")

        let sharp = BoardCornerStylePresetSnapshot(
            style: .sharp,
            continuousCurve: true,
            syncWithTileCorners: true
        )
        XCTAssertFalse(sharp.isRounded)
        XCTAssertEqual(sharp.effectiveCornerRadiusPoints, 0.0, accuracy: 0.0001)
        XCTAssertEqual(sharp.statusLabel, "Sharp")

        let pillowPlain = BoardCornerStylePresetSnapshot(
            style: .pillow,
            continuousCurve: false,
            syncWithTileCorners: false
        )
        XCTAssertEqual(pillowPlain.effectiveCornerRadiusPoints, 22.0, accuracy: 0.0001)
        XCTAssertEqual(pillowPlain.statusLabel, "Pillow")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardCornerStylePresetController()
        XCTAssertFalse(controller.selectStyle(.rounded))
        XCTAssertFalse(controller.setContinuousCurve(true))
        XCTAssertFalse(controller.setSyncWithTileCorners(false))

        XCTAssertTrue(controller.selectStyle(.soft))
        XCTAssertTrue(controller.setSyncWithTileCorners(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Soft (smooth, synced)")

        XCTAssertTrue(controller.selectStyle(.sharp))
        XCTAssertFalse(controller.setContinuousCurve(false))
        XCTAssertFalse(controller.setSyncWithTileCorners(false))
        XCTAssertTrue(controller.snapshot.continuousCurve)
        XCTAssertTrue(controller.snapshot.syncWithTileCorners)

        XCTAssertTrue(controller.selectStyle(.pillow))
        XCTAssertTrue(controller.setContinuousCurve(false))
        XCTAssertFalse(controller.snapshot.continuousCurve)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardCornerStylePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_corner_style_preset.v1"

        let store = UserDefaultsBoardCornerStylePresetStore(userDefaults: defaults, key: key)
        let controller = BoardCornerStylePresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.pillow))
        XCTAssertTrue(controller.setContinuousCurve(false))

        let reloaded = BoardCornerStylePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .pillow)
        XCTAssertFalse(reloaded.snapshot.continuousCurve)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardCornerStylePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.sharp))
        XCTAssertFalse(corrupted.setContinuousCurve(true))
        XCTAssertFalse(corrupted.setSyncWithTileCorners(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardCornerStylePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardCornerStylePresetStore: BoardCornerStylePresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardCornerStylePresetSnapshot()

            func load() throws -> BoardCornerStylePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardCornerStylePresetSnapshot) throws {
                throw BoardCornerStylePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardCornerStylePresetStore()
        let controller = BoardCornerStylePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardCornerStylePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let sharpCard = BoardCornerStylePresetCardView(
            snapshot: BoardCornerStylePresetSnapshot(style: .sharp, continuousCurve: true, syncWithTileCorners: true)
        )
        XCTAssertEqual(sharpCard.visualState, .squared)
        XCTAssertEqual(sharpCard.smoothCurveButtonLabel, "Smooth Curve: Disabled")
        XCTAssertEqual(sharpCard.syncTilesButtonLabel, "Sync Tiles: Disabled")
        XCTAssertEqual(sharpCard.accessibilitySummary, "Board corner style: Sharp")
        _ = sharpCard.body

        let softCard = BoardCornerStylePresetCardView(
            snapshot: BoardCornerStylePresetSnapshot(style: .soft, continuousCurve: true, syncWithTileCorners: false)
        )
        XCTAssertEqual(softCard.visualState, .soft)
        XCTAssertEqual(softCard.smoothCurveButtonLabel, "Smooth Curve: On")
        XCTAssertEqual(softCard.syncTilesButtonLabel, "Sync Tiles: Off")
        _ = softCard.body

        var selectedStyle: BoardCornerStyleOption?
        var toggledCurve = false
        var toggledSync = false
        let pillowCard = BoardCornerStylePresetCardView(
            snapshot: BoardCornerStylePresetSnapshot(style: .pillow, continuousCurve: true, syncWithTileCorners: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleContinuousCurve: { toggledCurve = true },
            onToggleSyncWithTileCorners: { toggledSync = true }
        )
        XCTAssertEqual(pillowCard.visualState, .plush)
        XCTAssertEqual(pillowCard.smoothCurveButtonLabel, "Smooth Curve: On")
        XCTAssertEqual(pillowCard.syncTilesButtonLabel, "Sync Tiles: On")
        XCTAssertTrue(pillowCard.accessibilitySummary.contains("Continuous smooth curve enabled"))
        XCTAssertTrue(pillowCard.accessibilitySummary.contains("Synced with tile corners"))
        pillowCard.onSelectStyle?(.rounded)
        pillowCard.onToggleContinuousCurve?()
        pillowCard.onToggleSyncWithTileCorners?()
        XCTAssertEqual(selectedStyle, .rounded)
        XCTAssertTrue(toggledCurve)
        XCTAssertTrue(toggledSync)
        _ = pillowCard.body

        var didReset = false
        let errorBanner = BoardCornerStylePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
