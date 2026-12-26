import XCTest
@testable import PuzzleGameCore

final class MilestoneAudioCuePreferencesIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testPreferencesHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            milestoneAudioCuePreferencesStore: InMemoryMilestoneAudioCuePreferencesStore(),
            generator: SeededGenerator(seed: 9901)
        )
        XCTAssertEqual(assembly.milestoneAudioCuePreferencesSnapshot, MilestoneAudioCuePreferencesSnapshot())

        XCTAssertTrue(assembly.selectMilestoneAudioCueStyle(.bell))
        XCTAssertTrue(assembly.setMilestoneAudioCueMinimumTile(512))
        XCTAssertEqual(assembly.milestoneAudioCuePreferencesSnapshot?.cueStyle, .bell)
        XCTAssertEqual(assembly.milestoneAudioCuePreferencesSnapshot?.minimumTileValue, 512)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.milestoneAudioCuePreferencesSnapshot)
        XCTAssertNil(rootView.milestoneAudioCuePreferencesError)
        _ = rootView.body

        rootView.onSelectMilestoneAudioCueStyle?(.synth)
        XCTAssertEqual(assembly.milestoneAudioCuePreferencesSnapshot?.cueStyle, .synth)

        rootView.onSelectMilestoneAudioCueMinimumTile?(1024)
        XCTAssertEqual(assembly.milestoneAudioCuePreferencesSnapshot?.minimumTileValue, 1024)
        rootView.onSelectMilestoneAudioCueMinimumTile?(999)
        XCTAssertEqual(assembly.milestoneAudioCuePreferencesSnapshot?.minimumTileValue, 1024)

        rootView.onToggleMilestoneAudioCueEnabled?()
        XCTAssertFalse(assembly.milestoneAudioCuePreferencesSnapshot?.isEnabled ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.milestoneAudioCuePreferencesSnapshot, MilestoneAudioCuePreferencesSnapshot())
        XCTAssertNil(assembly.lastMilestoneAudioCuePreferencesError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MilestoneAudioCuePreferencesIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "MilestoneAudioCuePreferencesIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-audio-cue-preferences".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.milestone_audio_cue_preferences.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 9902),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastMilestoneAudioCuePreferencesError, .corruptedData)

        XCTAssertFalse(assembly.setMilestoneAudioCueEnabled(false))
        XCTAssertFalse(assembly.selectMilestoneAudioCueStyle(.bell))
        XCTAssertFalse(assembly.setMilestoneAudioCueMinimumTile(1024))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.milestone_audio_cue_preferences.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.milestoneAudioCuePreferencesError, .corruptedData)
        _ = rootView.body

        rootView.onResetMilestoneAudioCuePreferences?()
        XCTAssertNil(assembly.lastMilestoneAudioCuePreferencesError)
        XCTAssertEqual(assembly.milestoneAudioCuePreferencesSnapshot, MilestoneAudioCuePreferencesSnapshot())
    }
    #endif
}
