import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardGridStylePresetTests: XCTestCase {
    func testSnapshotLineWidthsAndStatusLabels() {
        let defaultSnapshot = BoardGridStylePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .clean)
        XCTAssertFalse(defaultSnapshot.isStyled)
        XCTAssertEqual(defaultSnapshot.effectiveLineWidthPoints(forBoardDimension: 4, isDarkMode: true), 0.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Clean")

        let dotted = BoardGridStylePresetSnapshot(style: .dotted, scaleWithBoardSize: true, boostContrastInDarkMode: true)
        XCTAssertEqual(dotted.effectiveLineWidthPoints(forBoardDimension: 4, isDarkMode: false), 1.0, accuracy: 0.001)
        XCTAssertEqual(dotted.effectiveLineWidthPoints(forBoardDimension: 6, isDarkMode: false), 0.8, accuracy: 0.001)
        XCTAssertEqual(dotted.effectiveLineWidthPoints(forBoardDimension: 3, isDarkMode: false), 1.2, accuracy: 0.001)
        XCTAssertEqual(dotted.effectiveLineWidthPoints(forBoardDimension: 4, isDarkMode: true), 1.15, accuracy: 0.001)
        XCTAssertEqual(dotted.statusLabel, "Dotted (scaled, dark-boost)")

        let rawAccented = BoardGridStylePresetSnapshot(style: .accented, scaleWithBoardSize: false, boostContrastInDarkMode: false)
        XCTAssertEqual(rawAccented.effectiveLineWidthPoints(forBoardDimension: 6, isDarkMode: true), 2.0, accuracy: 0.001)
        XCTAssertEqual(rawAccented.statusLabel, "Accented")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardGridStylePresetController()
        XCTAssertFalse(controller.selectStyle(.clean))
        XCTAssertFalse(controller.setScaleWithBoardSize(false))
        XCTAssertFalse(controller.setBoostContrastInDarkMode(false))
        XCTAssertTrue(controller.snapshot.scaleWithBoardSize)
        XCTAssertTrue(controller.snapshot.boostContrastInDarkMode)

        XCTAssertTrue(controller.selectStyle(.dashed))
        XCTAssertTrue(controller.setBoostContrastInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Dashed (scaled)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardGridStylePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_grid_style_preset.v1"

        let store = UserDefaultsBoardGridStylePresetStore(userDefaults: defaults, key: key)
        let controller = BoardGridStylePresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.accented))
        XCTAssertTrue(controller.setScaleWithBoardSize(false))

        let reloaded = BoardGridStylePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .accented)
        XCTAssertFalse(reloaded.snapshot.scaleWithBoardSize)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardGridStylePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.dotted))
        XCTAssertFalse(corrupted.setScaleWithBoardSize(true))
        XCTAssertFalse(corrupted.setBoostContrastInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardGridStylePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardGridStylePresetStore: BoardGridStylePresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardGridStylePresetSnapshot()

            func load() throws -> BoardGridStylePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardGridStylePresetSnapshot) throws {
                throw BoardGridStylePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardGridStylePresetStore()
        let controller = BoardGridStylePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.accented))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardGridStylePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let cleanCard = BoardGridStylePresetCardView(
            snapshot: BoardGridStylePresetSnapshot(style: .clean, scaleWithBoardSize: true, boostContrastInDarkMode: true)
        )
        XCTAssertEqual(cleanCard.visualState, .minimal)
        XCTAssertEqual(cleanCard.scaleButtonLabel, "Size Scale: Disabled")
        XCTAssertEqual(cleanCard.darkBoostButtonLabel, "Dark Boost: Disabled")
        XCTAssertEqual(cleanCard.accessibilitySummary, "Board grid style: Clean")
        _ = cleanCard.body

        let dottedCard = BoardGridStylePresetCardView(
            snapshot: BoardGridStylePresetSnapshot(style: .dotted)
        )
        XCTAssertEqual(dottedCard.visualState, .patterned)
        _ = dottedCard.body

        var selectedStyle: BoardGridStyleOption?
        var toggledScale = false
        var toggledDark = false
        let accentedCard = BoardGridStylePresetCardView(
            snapshot: BoardGridStylePresetSnapshot(style: .accented, scaleWithBoardSize: true, boostContrastInDarkMode: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleScaleWithBoardSize: { toggledScale = true },
            onToggleBoostContrastInDarkMode: { toggledDark = true }
        )
        XCTAssertEqual(accentedCard.visualState, .bold)
        XCTAssertEqual(accentedCard.scaleButtonLabel, "Size Scale: On")
        XCTAssertEqual(accentedCard.darkBoostButtonLabel, "Dark Boost: On")
        XCTAssertTrue(accentedCard.accessibilitySummary.contains("Scaled for board size"))
        XCTAssertTrue(accentedCard.accessibilitySummary.contains("Dark mode contrast boost enabled"))
        accentedCard.onSelectStyle?(.dashed)
        accentedCard.onToggleScaleWithBoardSize?()
        accentedCard.onToggleBoostContrastInDarkMode?()
        XCTAssertEqual(selectedStyle, .dashed)
        XCTAssertTrue(toggledScale)
        XCTAssertTrue(toggledDark)
        _ = accentedCard.body

        var didReset = false
        let errorBanner = BoardGridStylePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
