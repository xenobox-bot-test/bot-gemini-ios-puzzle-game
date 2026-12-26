import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardContrastPresetTests: XCTestCase {
    func testLevelsSnapshotAndControllerTransitions() {
        XCTAssertLessThan(BoardContrastLevel.standard.borderOpacity, BoardContrastLevel.high.borderOpacity)
        XCTAssertLessThan(BoardContrastLevel.high.borderOpacity, BoardContrastLevel.ultra.borderOpacity)

        let controller = BoardContrastPresetController()
        XCTAssertEqual(controller.snapshot, BoardContrastPresetSnapshot())
        XCTAssertEqual(controller.snapshot.statusLabel, "Standard contrast")
        XCTAssertFalse(controller.selectLevel(.standard))
        XCTAssertFalse(controller.setBoldTileLabels(false))
        XCTAssertFalse(controller.setOutlineEmptyCells(false))

        XCTAssertTrue(controller.setBoldTileLabels(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Standard (bold)")
        XCTAssertTrue(controller.selectLevel(.high))
        XCTAssertEqual(controller.snapshot.statusLabel, "High (bold)")
        XCTAssertTrue(controller.setOutlineEmptyCells(true))
        XCTAssertTrue(controller.snapshot.outlineEmptyCells)
        XCTAssertEqual(controller.snapshot.statusLabel, "High (bold, outlines)")
        XCTAssertTrue(controller.selectLevel(.ultra))
        XCTAssertEqual(controller.snapshot.statusLabel, "Ultra (bold, outlines)")
        XCTAssertTrue(controller.setBoldTileLabels(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Ultra (outlines)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardContrastPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_contrast_preset.v1"

        let store = UserDefaultsBoardContrastPresetStore(userDefaults: defaults, key: key)
        let controller = BoardContrastPresetController(store: store)
        XCTAssertTrue(controller.selectLevel(.high))
        XCTAssertTrue(controller.setBoldTileLabels(true))

        let reloaded = BoardContrastPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.level, .high)
        XCTAssertTrue(reloaded.snapshot.boldTileLabels)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"level":"neon","boldTileLabels":true,"outlineEmptyCells":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = BoardContrastPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectLevel(.ultra))
            XCTAssertFalse(corrupted.setBoldTileLabels(false))
            XCTAssertFalse(corrupted.setOutlineEmptyCells(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, BoardContrastPresetSnapshot())
        }
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardContrastPresetStore: BoardContrastPresetStore {
            private(set) var clearCount = 0
            var errorToThrow: Error = BoardContrastPresetError.saveFailed
            private let snapshot = BoardContrastPresetSnapshot()

            func load() throws -> BoardContrastPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardContrastPresetSnapshot) throws {
                throw errorToThrow
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardContrastPresetStore()
        let controller = BoardContrastPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectLevel(.high))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        store.errorToThrow = NSError(domain: "BoardContrastPresetTests", code: 1)
        XCTAssertFalse(controller.setBoldTileLabels(true))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardContrastPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let standardCard = BoardContrastPresetCardView(snapshot: BoardContrastPresetSnapshot())
        XCTAssertEqual(standardCard.visualState, .standard)
        _ = standardCard.body

        var selectedLevel: BoardContrastLevel?
        var toggledBold = false
        var toggledOutlines = false
        let highCard = BoardContrastPresetCardView(
            snapshot: BoardContrastPresetSnapshot(level: .high, boldTileLabels: true, outlineEmptyCells: true),
            onSelectLevel: { selectedLevel = $0 },
            onToggleBoldLabels: { toggledBold = true },
            onToggleOutlineEmptyCells: { toggledOutlines = true }
        )
        XCTAssertEqual(highCard.visualState, .high)
        XCTAssertTrue(highCard.accessibilitySummary.contains("Bold tile labels"))
        XCTAssertTrue(highCard.accessibilitySummary.contains("Empty cell outlines"))
        highCard.onSelectLevel?(.ultra)
        highCard.onToggleBoldLabels?()
        highCard.onToggleOutlineEmptyCells?()
        XCTAssertEqual(selectedLevel, .ultra)
        XCTAssertTrue(toggledBold)
        XCTAssertTrue(toggledOutlines)
        _ = highCard.body

        let ultraCard = BoardContrastPresetCardView(snapshot: BoardContrastPresetSnapshot(level: .ultra))
        XCTAssertEqual(ultraCard.visualState, .ultra)
        _ = ultraCard.body

        let errorBanner = BoardContrastPresetErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
