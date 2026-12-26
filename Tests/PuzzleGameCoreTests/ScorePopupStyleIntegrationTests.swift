import XCTest
@testable import PuzzleGameCore

final class ScorePopupStyleIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testScorePopupStyleHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            scorePopupStyleStore: InMemoryScorePopupStyleStore(),
            generator: SeededGenerator(seed: 10061)
        )
        XCTAssertEqual(assembly.scorePopupStyleSnapshot, ScorePopupStyleSnapshot())

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.scorePopupStyleSnapshot)
        XCTAssertNil(rootView.scorePopupStyleError)
        _ = rootView.body

        rootView.onSelectScorePopupStyle?(.bold)
        XCTAssertEqual(assembly.scorePopupStyleSnapshot?.style, .bold)

        rootView.onSelectScorePopupMinimumPoints?(32)
        XCTAssertEqual(assembly.scorePopupStyleSnapshot?.minimumPointsToShow, 32)

        rootView.onToggleScorePopupPlusSign?()
        XCTAssertFalse(assembly.scorePopupStyleSnapshot?.showPlusSign ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.scorePopupStyleSnapshot, ScorePopupStyleSnapshot())
        XCTAssertNil(assembly.lastScorePopupStyleError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ScorePopupStyleIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "ScorePopupStyleIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-score-popup-style".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.score_popup_style.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10062),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastScorePopupStyleError, .corruptedData)

        XCTAssertFalse(assembly.selectScorePopupStyle(.hidden))
        XCTAssertFalse(assembly.setScorePopupMinimumPoints(64))
        XCTAssertFalse(assembly.setScorePopupShowPlusSign(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.score_popup_style.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.scorePopupStyleError, .corruptedData)
        _ = rootView.body

        rootView.onResetScorePopupStyle?()
        XCTAssertNil(assembly.lastScorePopupStyleError)
        XCTAssertEqual(assembly.scorePopupStyleSnapshot, ScorePopupStyleSnapshot())
    }
    #endif
}
