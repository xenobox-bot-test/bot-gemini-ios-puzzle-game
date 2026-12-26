import XCTest
@testable import PuzzleGameCore

final class ScoreBadgeLayoutPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testScoreBadgeLayoutPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            scoreBadgeLayoutPresetStore: InMemoryScoreBadgeLayoutPresetStore(),
            generator: SeededGenerator(seed: 10153)
        )
        XCTAssertEqual(assembly.scoreBadgeLayoutPresetSnapshot, ScoreBadgeLayoutPresetSnapshot())

        XCTAssertTrue(assembly.selectScoreBadgeLayout(.stacked))
        XCTAssertEqual(assembly.scoreBadgeLayoutPresetSnapshot?.layout, .stacked)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.scoreBadgeLayoutPresetSnapshot)
        XCTAssertNil(rootView.scoreBadgeLayoutPresetError)
        _ = rootView.body

        rootView.onSelectScoreBadgeLayout?(.wide)
        XCTAssertEqual(assembly.scoreBadgeLayoutPresetSnapshot?.layout, .wide)

        rootView.onToggleScoreBadgeShowBestDelta?()
        XCTAssertFalse(assembly.scoreBadgeLayoutPresetSnapshot?.showBestDelta ?? true)

        rootView.onToggleScoreBadgeAlignNumbersTrailing?()
        XCTAssertTrue(assembly.scoreBadgeLayoutPresetSnapshot?.alignNumbersTrailing ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.scoreBadgeLayoutPresetSnapshot, ScoreBadgeLayoutPresetSnapshot())
        XCTAssertNil(assembly.lastScoreBadgeLayoutPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ScoreBadgeLayoutPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "ScoreBadgeLayoutPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-score-badge-layout-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.score_badge_layout_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10154),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastScoreBadgeLayoutPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectScoreBadgeLayout(.compact))
        XCTAssertFalse(assembly.setScoreBadgeShowBestDelta(false))
        XCTAssertFalse(assembly.setScoreBadgeAlignNumbersTrailing(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.score_badge_layout_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.scoreBadgeLayoutPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetScoreBadgeLayoutPreset?()
        XCTAssertNil(assembly.lastScoreBadgeLayoutPresetError)
        XCTAssertEqual(assembly.scoreBadgeLayoutPresetSnapshot, ScoreBadgeLayoutPresetSnapshot())
    }
    #endif
}
