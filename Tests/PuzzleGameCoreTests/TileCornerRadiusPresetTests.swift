import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileCornerRadiusPresetTests: XCTestCase {
    func testSnapshotRadiusCalculationsAndStatusLabels() {
        let defaultSnapshot = TileCornerRadiusPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.option, .rounded)
        XCTAssertTrue(defaultSnapshot.scaleWithTileSize)
        XCTAssertFalse(defaultSnapshot.matchBoardCorner)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(forTileSidePoints: 72.0), 10.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(forTileSidePoints: 36.0), 5.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Rounded (scaled)")

        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(forTileSidePoints: 0.0), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(forTileSidePoints: -12.0), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(forTileSidePoints: .nan), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(forTileSidePoints: .infinity), 0.0)

        let sharp = TileCornerRadiusPresetSnapshot(option: .sharp, scaleWithTileSize: true, matchBoardCorner: true)
        XCTAssertEqual(sharp.effectiveRadiusPoints(forTileSidePoints: 72.0), 0.0)
        XCTAssertEqual(sharp.statusLabel, "Sharp")

        let fixedPill = TileCornerRadiusPresetSnapshot(option: .pill, scaleWithTileSize: false, matchBoardCorner: false)
        XCTAssertEqual(fixedPill.effectiveRadiusPoints(forTileSidePoints: 30.0), 15.0, accuracy: 0.001)
        XCTAssertEqual(fixedPill.statusLabel, "Pill (22pt)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileCornerRadiusPresetController()
        XCTAssertFalse(controller.selectOption(.rounded))
        XCTAssertFalse(controller.setScaleWithTileSize(true))
        XCTAssertFalse(controller.setMatchBoardCorner(false))

        XCTAssertTrue(controller.selectOption(.crisp))
        XCTAssertTrue(controller.setMatchBoardCorner(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp (scaled, board sync)")
        XCTAssertTrue(controller.setScaleWithTileSize(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp (board sync)")

        XCTAssertTrue(controller.selectOption(.sharp))
        XCTAssertFalse(controller.snapshot.isRounded)
        XCTAssertFalse(controller.setScaleWithTileSize(true))
        XCTAssertFalse(controller.setMatchBoardCorner(false))
        XCTAssertFalse(controller.snapshot.scaleWithTileSize)
        XCTAssertTrue(controller.snapshot.matchBoardCorner)
        XCTAssertEqual(controller.snapshot.statusLabel, "Sharp")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileCornerRadiusPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_corner_radius_preset.v1"

        let store = UserDefaultsTileCornerRadiusPresetStore(userDefaults: defaults, key: key)
        let controller = TileCornerRadiusPresetController(store: store)
        XCTAssertTrue(controller.selectOption(.pill))
        XCTAssertTrue(controller.setMatchBoardCorner(true))

        let reloaded = TileCornerRadiusPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.option, .pill)
        XCTAssertTrue(reloaded.snapshot.matchBoardCorner)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileCornerRadiusPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectOption(.sharp))
        XCTAssertFalse(corrupted.setScaleWithTileSize(false))
        XCTAssertFalse(corrupted.setMatchBoardCorner(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileCornerRadiusPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileCornerRadiusPresetStore: TileCornerRadiusPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileCornerRadiusPresetSnapshot()

            func load() throws -> TileCornerRadiusPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileCornerRadiusPresetSnapshot) throws {
                throw TileCornerRadiusPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileCornerRadiusPresetStore()
        let controller = TileCornerRadiusPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectOption(.pill))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileCornerRadiusPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let sharpCard = TileCornerRadiusPresetCardView(
            snapshot: TileCornerRadiusPresetSnapshot(option: .sharp, scaleWithTileSize: true, matchBoardCorner: true)
        )
        XCTAssertEqual(sharpCard.visualState, .sharp)
        XCTAssertEqual(sharpCard.scaleButtonLabel, "Scale: Disabled")
        XCTAssertEqual(sharpCard.boardSyncButtonLabel, "Board Sync: Disabled")
        XCTAssertEqual(sharpCard.accessibilitySummary, "Tile corner radius: Sharp")
        _ = sharpCard.body

        let softenedCard = TileCornerRadiusPresetCardView(
            snapshot: TileCornerRadiusPresetSnapshot(option: .crisp)
        )
        XCTAssertEqual(softenedCard.visualState, .softened)
        _ = softenedCard.body

        var selectedOption: TileCornerRadiusOption?
        var toggledScale = false
        var toggledSync = false
        let pillCard = TileCornerRadiusPresetCardView(
            snapshot: TileCornerRadiusPresetSnapshot(option: .pill, scaleWithTileSize: true, matchBoardCorner: true),
            onSelectOption: { selectedOption = $0 },
            onToggleScaleWithTileSize: { toggledScale = true },
            onToggleMatchBoardCorner: { toggledSync = true }
        )
        XCTAssertEqual(pillCard.visualState, .pill)
        XCTAssertTrue(pillCard.accessibilitySummary.contains("Scaled with tile size"))
        XCTAssertTrue(pillCard.accessibilitySummary.contains("Matched to board corner"))
        pillCard.onSelectOption?(.rounded)
        pillCard.onToggleScaleWithTileSize?()
        pillCard.onToggleMatchBoardCorner?()
        XCTAssertEqual(selectedOption, .rounded)
        XCTAssertTrue(toggledScale)
        XCTAssertTrue(toggledSync)
        _ = pillCard.body

        var didReset = false
        let errorBanner = TileCornerRadiusPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
