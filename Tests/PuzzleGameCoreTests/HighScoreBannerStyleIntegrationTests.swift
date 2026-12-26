import XCTest
@testable import PuzzleGameCore

final class HighScoreBannerStyleIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testHighScoreBannerStyleHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            highScoreBannerStyleStore: InMemoryHighScoreBannerStyleStore(),
            generator: SeededGenerator(seed: 10105)
        )
        XCTAssertEqual(assembly.highScoreBannerStyleSnapshot, HighScoreBannerStyleSnapshot())

        XCTAssertTrue(assembly.selectHighScoreBannerVariant(.celebration))
        XCTAssertEqual(assembly.highScoreBannerStyleSnapshot?.variant, .celebration)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.highScoreBannerStyleSnapshot)
        XCTAssertNil(rootView.highScoreBannerStyleError)
        _ = rootView.body

        rootView.onSelectHighScoreBannerVariant?(.minimal)
        XCTAssertEqual(assembly.highScoreBannerStyleSnapshot?.variant, .minimal)

        rootView.onToggleHighScoreBannerDeltaPoints?()
        XCTAssertFalse(assembly.highScoreBannerStyleSnapshot?.showDeltaPoints ?? true)

        rootView.onSelectHighScoreBannerAutoDismissSeconds?(8)
        XCTAssertEqual(assembly.highScoreBannerStyleSnapshot?.autoDismissSeconds, 8)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.highScoreBannerStyleSnapshot, HighScoreBannerStyleSnapshot())
        XCTAssertNil(assembly.lastHighScoreBannerStyleError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("HighScoreBannerStyleIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "HighScoreBannerStyleIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-high-score-banner-style".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.high_score_banner_style.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10106),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastHighScoreBannerStyleError, .corruptedData)

        XCTAssertFalse(assembly.selectHighScoreBannerVariant(.hidden))
        XCTAssertFalse(assembly.setHighScoreBannerShowDeltaPoints(false))
        XCTAssertFalse(assembly.selectHighScoreBannerAutoDismissSeconds(3))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.high_score_banner_style.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.highScoreBannerStyleError, .corruptedData)
        _ = rootView.body

        rootView.onResetHighScoreBannerStyle?()
        XCTAssertNil(assembly.lastHighScoreBannerStyleError)
        XCTAssertEqual(assembly.highScoreBannerStyleSnapshot, HighScoreBannerStyleSnapshot())
    }
    #endif
}
