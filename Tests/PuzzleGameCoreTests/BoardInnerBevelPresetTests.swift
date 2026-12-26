import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardInnerBevelPresetTests: XCTestCase {
    func testSnapshotDepthGuardsAndStatusLabels() {
        let defaultSnapshot = BoardInnerBevelPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.depth, .whisper)
        XCTAssertTrue(defaultSnapshot.softenInDarkMode)
        XCTAssertTrue(defaultSnapshot.matchBoardCornerRadius)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveDepthPoints(isDarkMode: false), 1.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveDepthPoints(isDarkMode: true), 0.6, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Whisper (dark-soft, corner-match)")

        let flat = BoardInnerBevelPresetSnapshot(
            depth: .flat,
            softenInDarkMode: true,
            matchBoardCornerRadius: true
        )
        XCTAssertFalse(flat.isEnabled)
        XCTAssertEqual(flat.effectiveDepthPoints(isDarkMode: false), 0.0, accuracy: 0.0001)
        XCTAssertEqual(flat.statusLabel, "Flat")

        let carvedPlain = BoardInnerBevelPresetSnapshot(
            depth: .carved,
            softenInDarkMode: false,
            matchBoardCornerRadius: false
        )
        XCTAssertEqual(carvedPlain.effectiveDepthPoints(isDarkMode: true), 3.75, accuracy: 0.0001)
        XCTAssertEqual(carvedPlain.statusLabel, "Carved")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardInnerBevelPresetController()
        XCTAssertFalse(controller.selectDepth(.whisper))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertFalse(controller.setMatchBoardCornerRadius(true))

        XCTAssertTrue(controller.selectDepth(.medium))
        XCTAssertTrue(controller.setMatchBoardCornerRadius(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (dark-soft)")

        XCTAssertTrue(controller.selectDepth(.flat))
        XCTAssertFalse(controller.setSoftenInDarkMode(false))
        XCTAssertFalse(controller.setMatchBoardCornerRadius(true))
        XCTAssertTrue(controller.snapshot.softenInDarkMode)
        XCTAssertFalse(controller.snapshot.matchBoardCornerRadius)

        XCTAssertTrue(controller.selectDepth(.carved))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardInnerBevelPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_inner_bevel_preset.v1"

        let store = UserDefaultsBoardInnerBevelPresetStore(userDefaults: defaults, key: key)
        let controller = BoardInnerBevelPresetController(store: store)
        XCTAssertTrue(controller.selectDepth(.carved))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))

        let reloaded = BoardInnerBevelPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.depth, .carved)
        XCTAssertFalse(reloaded.snapshot.softenInDarkMode)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardInnerBevelPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectDepth(.flat))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(true))
        XCTAssertFalse(corrupted.setMatchBoardCornerRadius(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardInnerBevelPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardInnerBevelPresetStore: BoardInnerBevelPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardInnerBevelPresetSnapshot()

            func load() throws -> BoardInnerBevelPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardInnerBevelPresetSnapshot) throws {
                throw BoardInnerBevelPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardInnerBevelPresetStore()
        let controller = BoardInnerBevelPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectDepth(.medium))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardInnerBevelPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let flatCard = BoardInnerBevelPresetCardView(
            snapshot: BoardInnerBevelPresetSnapshot(depth: .flat, softenInDarkMode: true, matchBoardCornerRadius: true)
        )
        XCTAssertEqual(flatCard.visualState, .flat)
        XCTAssertEqual(flatCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(flatCard.cornerMatchButtonLabel, "Corner Match: Disabled")
        XCTAssertEqual(flatCard.accessibilitySummary, "Board inner bevel: Flat")
        _ = flatCard.body

        let whisperCard = BoardInnerBevelPresetCardView(
            snapshot: BoardInnerBevelPresetSnapshot(depth: .whisper, softenInDarkMode: true, matchBoardCornerRadius: false)
        )
        XCTAssertEqual(whisperCard.visualState, .subtle)
        XCTAssertEqual(whisperCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(whisperCard.cornerMatchButtonLabel, "Corner Match: Off")
        _ = whisperCard.body

        var selectedDepth: BoardInnerBevelDepth?
        var toggledDark = false
        var toggledCorner = false
        let carvedCard = BoardInnerBevelPresetCardView(
            snapshot: BoardInnerBevelPresetSnapshot(depth: .carved, softenInDarkMode: true, matchBoardCornerRadius: true),
            onSelectDepth: { selectedDepth = $0 },
            onToggleSoftenInDarkMode: { toggledDark = true },
            onToggleMatchBoardCornerRadius: { toggledCorner = true }
        )
        XCTAssertEqual(carvedCard.visualState, .sculpted)
        XCTAssertEqual(carvedCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertEqual(carvedCard.cornerMatchButtonLabel, "Corner Match: On")
        XCTAssertTrue(carvedCard.accessibilitySummary.contains("Softened in dark mode"))
        XCTAssertTrue(carvedCard.accessibilitySummary.contains("Matched to board corner radius"))
        carvedCard.onSelectDepth?(.medium)
        carvedCard.onToggleSoftenInDarkMode?()
        carvedCard.onToggleMatchBoardCornerRadius?()
        XCTAssertEqual(selectedDepth, .medium)
        XCTAssertTrue(toggledDark)
        XCTAssertTrue(toggledCorner)
        _ = carvedCard.body

        var didReset = false
        let errorBanner = BoardInnerBevelPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
