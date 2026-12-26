import XCTest
@testable import PuzzleGameCore

final class ScoreMilestoneAlertPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testScoreMilestoneAlertPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            scoreMilestoneAlertPresetStore: InMemoryScoreMilestoneAlertPresetStore(),
            generator: SeededGenerator(seed: 10137)
        )
        XCTAssertEqual(assembly.scoreMilestoneAlertPresetSnapshot, ScoreMilestoneAlertPresetSnapshot())

        XCTAssertTrue(assembly.selectScoreMilestoneAlertStyle(.subtle))
        XCTAssertEqual(assembly.scoreMilestoneAlertPresetSnapshot?.style, .subtle)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.scoreMilestoneAlertPresetSnapshot)
        XCTAssertNil(rootView.scoreMilestoneAlertPresetError)
        _ = rootView.body

        rootView.onSelectScoreMilestoneAlertStyle?(.celebration)
        XCTAssertEqual(assembly.scoreMilestoneAlertPresetSnapshot?.style, .celebration)

        rootView.onToggleScoreMilestoneAlertRespectDoNotDisturb?()
        XCTAssertFalse(assembly.scoreMilestoneAlertPresetSnapshot?.respectDoNotDisturb ?? true)

        rootView.onToggleScoreMilestoneAlertBoostHighContrast?()
        XCTAssertFalse(assembly.scoreMilestoneAlertPresetSnapshot?.boostHighContrast ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.scoreMilestoneAlertPresetSnapshot, ScoreMilestoneAlertPresetSnapshot())
        XCTAssertNil(assembly.lastScoreMilestoneAlertPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ScoreMilestoneAlertPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "ScoreMilestoneAlertPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-score-milestone-alert-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.score_milestone_alert_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10138),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastScoreMilestoneAlertPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectScoreMilestoneAlertStyle(.off))
        XCTAssertFalse(assembly.setScoreMilestoneAlertRespectDoNotDisturb(false))
        XCTAssertFalse(assembly.setScoreMilestoneAlertBoostHighContrast(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.score_milestone_alert_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.scoreMilestoneAlertPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetScoreMilestoneAlertPreset?()
        XCTAssertNil(assembly.lastScoreMilestoneAlertPresetError)
        XCTAssertEqual(assembly.scoreMilestoneAlertPresetSnapshot, ScoreMilestoneAlertPresetSnapshot())
    }
    #endif
}
