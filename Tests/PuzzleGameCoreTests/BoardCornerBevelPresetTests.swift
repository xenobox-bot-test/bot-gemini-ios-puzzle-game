import XCTest
@testable import PuzzleGameCore

final class BoardCornerBevelPresetTests: XCTestCase {
    func testSnapshotWidthGuardsAndStatusLabels() {
        let defaultSnapshot = BoardCornerBevelPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveWidth(), 1.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveWidth(isDarkMode: true), 0.7, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (themed, dark-soft)")

        let offSnapshot = BoardCornerBevelPresetSnapshot(
            style: .off,
            matchBoardTheme: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveWidth(), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let pronouncedPlain = BoardCornerBevelPresetSnapshot(
            style: .pronounced,
            matchBoardTheme: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(pronouncedPlain.effectiveWidth(isDarkMode: true), 3.5, accuracy: 0.0001)
        XCTAssertEqual(pronouncedPlain.statusLabel, "Pronounced")
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardCornerBevelPresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setMatchBoardTheme(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.crisp))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Crisp (themed)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setMatchBoardTheme(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.matchBoardTheme)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardCornerBevelPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_corner_bevel_preset.v1"
        let store = UserDefaultsBoardCornerBevelPresetStore(userDefaults: defaults, key: key)
        let controller = BoardCornerBevelPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.pronounced))
        XCTAssertTrue(controller.setMatchBoardTheme(false))
        let reloaded = BoardCornerBevelPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-board-corner-bevel".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardCornerBevelPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setMatchBoardTheme(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardCornerBevelPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardCornerBevelPresetStore {
            func load() throws -> BoardCornerBevelPresetSnapshot {
                BoardCornerBevelPresetSnapshot()
            }
            func save(_ snapshot: BoardCornerBevelPresetSnapshot) throws {
                throw BoardCornerBevelPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardCornerBevelPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.pronounced))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardCornerBevelPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardCornerBevelPresetCardView(
            snapshot: BoardCornerBevelPresetSnapshot(style: .off, matchBoardTheme: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.themeMatchButtonLabel, "Theme Match: Disabled")
        XCTAssertEqual(offCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board corner bevel: Off")
        _ = offCard.body

        let lightCard = BoardCornerBevelPresetCardView(
            snapshot: BoardCornerBevelPresetSnapshot(style: .soft, matchBoardTheme: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.themeMatchButtonLabel, "Theme Match: On")
        XCTAssertEqual(lightCard.darkSoftButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: BoardCornerBevelStyle?
        let pronouncedCard = BoardCornerBevelPresetCardView(
            snapshot: BoardCornerBevelPresetSnapshot(style: .pronounced, matchBoardTheme: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.crisp)
        XCTAssertEqual(selected, .crisp)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardCornerBevelPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
