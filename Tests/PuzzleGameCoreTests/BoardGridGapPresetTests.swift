import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardGridGapPresetTests: XCTestCase {
    func testSnapshotEffectiveGapAndStatusLabels() {
        let defaultSnapshot = BoardGridGapPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.gap, .balanced)
        XCTAssertTrue(defaultSnapshot.scaleForLargeBoards)
        XCTAssertFalse(defaultSnapshot.matchOuterPadding)
        XCTAssertEqual(defaultSnapshot.effectiveGapPoints(boardSize: 4), 8.0)
        XCTAssertEqual(defaultSnapshot.effectiveGapPoints(boardSize: 5), 6.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Balanced (scaled)")

        let tight = BoardGridGapPresetSnapshot(
            gap: .tight,
            scaleForLargeBoards: true,
            matchOuterPadding: false
        )
        XCTAssertEqual(tight.effectiveGapPoints(boardSize: 6), 2.0)

        let plain = BoardGridGapPresetSnapshot(
            gap: .airy,
            scaleForLargeBoards: false,
            matchOuterPadding: false
        )
        XCTAssertEqual(plain.effectiveGapPoints(boardSize: 6), 12.0)
        XCTAssertEqual(plain.statusLabel, "Airy")

        let wideMatched = BoardGridGapPresetSnapshot(
            gap: .wide,
            scaleForLargeBoards: true,
            matchOuterPadding: true
        )
        XCTAssertEqual(wideMatched.effectiveGapPoints(boardSize: 4), 16.0)
        XCTAssertEqual(wideMatched.statusLabel, "Wide (scaled, matched)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardGridGapPresetController()
        XCTAssertFalse(controller.selectGap(.balanced))
        XCTAssertFalse(controller.setScaleForLargeBoards(true))
        XCTAssertFalse(controller.setMatchOuterPadding(false))

        XCTAssertTrue(controller.selectGap(.wide))
        XCTAssertTrue(controller.setScaleForLargeBoards(false))
        XCTAssertTrue(controller.setMatchOuterPadding(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Wide (matched)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardGridGapPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_grid_gap_preset.v1"

        let store = UserDefaultsBoardGridGapPresetStore(userDefaults: defaults, key: key)
        let controller = BoardGridGapPresetController(store: store)
        XCTAssertTrue(controller.selectGap(.airy))
        XCTAssertTrue(controller.setMatchOuterPadding(true))

        let reloaded = BoardGridGapPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.gap, .airy)
        XCTAssertTrue(reloaded.snapshot.matchOuterPadding)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardGridGapPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectGap(.tight))
        XCTAssertFalse(corrupted.setScaleForLargeBoards(false))
        XCTAssertFalse(corrupted.setMatchOuterPadding(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardGridGapPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardGridGapPresetStore: BoardGridGapPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardGridGapPresetSnapshot()

            func load() throws -> BoardGridGapPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardGridGapPresetSnapshot) throws {
                throw BoardGridGapPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardGridGapPresetStore()
        let controller = BoardGridGapPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectGap(.tight))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardGridGapPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let compactCard = BoardGridGapPresetCardView(
            snapshot: BoardGridGapPresetSnapshot(gap: .tight)
        )
        XCTAssertEqual(compactCard.visualState, .compact)
        _ = compactCard.body

        let standardCard = BoardGridGapPresetCardView(
            snapshot: BoardGridGapPresetSnapshot(gap: .balanced)
        )
        XCTAssertEqual(standardCard.visualState, .standard)
        _ = standardCard.body

        var selectedGap: BoardGridGapOption?
        var toggledScale = false
        var toggledMatch = false
        let spaciousCard = BoardGridGapPresetCardView(
            snapshot: BoardGridGapPresetSnapshot(gap: .wide, scaleForLargeBoards: true, matchOuterPadding: true),
            onSelectGap: { selectedGap = $0 },
            onToggleScaleForLargeBoards: { toggledScale = true },
            onToggleMatchOuterPadding: { toggledMatch = true }
        )
        XCTAssertEqual(spaciousCard.visualState, .spacious)
        XCTAssertTrue(spaciousCard.accessibilitySummary.contains("Scaled for large boards"))
        XCTAssertTrue(spaciousCard.accessibilitySummary.contains("Matched to outer padding"))
        spaciousCard.onSelectGap?(.airy)
        spaciousCard.onToggleScaleForLargeBoards?()
        spaciousCard.onToggleMatchOuterPadding?()
        XCTAssertEqual(selectedGap, .airy)
        XCTAssertTrue(toggledScale)
        XCTAssertTrue(toggledMatch)
        _ = spaciousCard.body

        var didReset = false
        let errorBanner = BoardGridGapPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
