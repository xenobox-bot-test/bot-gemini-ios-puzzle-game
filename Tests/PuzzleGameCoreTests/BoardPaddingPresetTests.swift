import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardPaddingPresetTests: XCTestCase {
    func testOptionsSnapshotAndEffectiveMargins() {
        XCTAssertLessThan(BoardPaddingOption.tight.outerMarginPoints, BoardPaddingOption.standard.outerMarginPoints)
        XCTAssertLessThan(BoardPaddingOption.standard.outerMarginPoints, BoardPaddingOption.roomy.outerMarginPoints)
        XCTAssertLessThan(BoardPaddingOption.roomy.outerMarginPoints, BoardPaddingOption.focus.outerMarginPoints)

        let defaultSnapshot = BoardPaddingPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.option, .standard)
        XCTAssertEqual(defaultSnapshot.effectiveMarginPoints(isLandscape: false), 16.0)
        XCTAssertEqual(defaultSnapshot.effectiveMarginPoints(isLandscape: true), 8.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Standard (centered, compact land)")

        let bareSnapshot = BoardPaddingPresetSnapshot(option: .roomy, centerVertically: false, compactInLandscape: false)
        XCTAssertEqual(bareSnapshot.effectiveMarginPoints(isLandscape: true), 28.0)
        XCTAssertEqual(bareSnapshot.statusLabel, "Roomy (28pt)")

        let tightLandscape = BoardPaddingPresetSnapshot(option: .tight, centerVertically: false, compactInLandscape: true)
        XCTAssertEqual(tightLandscape.effectiveMarginPoints(isLandscape: true), 4.0)
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = BoardPaddingPresetController()
        XCTAssertFalse(controller.selectOption(.standard))
        XCTAssertFalse(controller.setCenterVertically(true))
        XCTAssertFalse(controller.setCompactInLandscape(true))

        XCTAssertTrue(controller.selectOption(.focus))
        XCTAssertTrue(controller.setCompactInLandscape(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Focus (centered)")

        XCTAssertTrue(controller.setCenterVertically(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Focus (40pt)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardPaddingPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_padding_preset.v1"

        let store = UserDefaultsBoardPaddingPresetStore(userDefaults: defaults, key: key)
        let controller = BoardPaddingPresetController(store: store)
        XCTAssertTrue(controller.selectOption(.roomy))
        XCTAssertTrue(controller.setCenterVertically(false))

        let reloaded = BoardPaddingPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.option, .roomy)
        XCTAssertFalse(reloaded.snapshot.centerVertically)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"option":"huge","centerVertically":true,"compactInLandscape":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = BoardPaddingPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectOption(.tight))
            XCTAssertFalse(corrupted.setCenterVertically(false))
            XCTAssertFalse(corrupted.setCompactInLandscape(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, BoardPaddingPresetSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let compactCard = BoardPaddingPresetCardView(
            snapshot: BoardPaddingPresetSnapshot(option: .tight)
        )
        XCTAssertEqual(compactCard.visualState, .compact)
        _ = compactCard.body

        let balancedCard = BoardPaddingPresetCardView(
            snapshot: BoardPaddingPresetSnapshot(option: .standard)
        )
        XCTAssertEqual(balancedCard.visualState, .balanced)
        _ = balancedCard.body

        var selectedOption: BoardPaddingOption?
        var toggledCenter = false
        var toggledCompact = false
        let spaciousCard = BoardPaddingPresetCardView(
            snapshot: BoardPaddingPresetSnapshot(option: .focus, centerVertically: true, compactInLandscape: true),
            onSelectOption: { selectedOption = $0 },
            onToggleCenterVertically: { toggledCenter = true },
            onToggleCompactInLandscape: { toggledCompact = true }
        )
        XCTAssertEqual(spaciousCard.visualState, .spacious)
        XCTAssertTrue(spaciousCard.accessibilitySummary.contains("Vertically centered"))
        XCTAssertTrue(spaciousCard.accessibilitySummary.contains("Compact landscape margins enabled"))
        spaciousCard.onSelectOption?(.tight)
        spaciousCard.onToggleCenterVertically?()
        spaciousCard.onToggleCompactInLandscape?()
        XCTAssertEqual(selectedOption, .tight)
        XCTAssertTrue(toggledCenter)
        XCTAssertTrue(toggledCompact)
        _ = spaciousCard.body

        var didReset = false
        let errorBanner = BoardPaddingPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardPaddingPresetStore: BoardPaddingPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardPaddingPresetSnapshot()

            func load() throws -> BoardPaddingPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardPaddingPresetSnapshot) throws {
                throw BoardPaddingPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardPaddingPresetStore()
        let controller = BoardPaddingPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectOption(.roomy))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardPaddingPresetSnapshot())
    }
}
