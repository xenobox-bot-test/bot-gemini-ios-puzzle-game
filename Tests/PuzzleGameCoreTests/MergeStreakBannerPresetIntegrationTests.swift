import XCTest
@testable import PuzzleGameCore

final class MergeStreakBannerPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMergeStreakBannerPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            mergeStreakBannerPresetStore: InMemoryMergeStreakBannerPresetStore(),
            generator: SeededGenerator(seed: 10143)
        )
        XCTAssertEqual(assembly.mergeStreakBannerPresetSnapshot, MergeStreakBannerPresetSnapshot())

        XCTAssertTrue(assembly.selectMergeStreakBannerStyle(.expanded))
        XCTAssertEqual(assembly.mergeStreakBannerPresetSnapshot?.style, .expanded)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.mergeStreakBannerPresetSnapshot)
        XCTAssertNil(rootView.mergeStreakBannerPresetError)
        _ = rootView.body

        rootView.onSelectMergeStreakBannerStyle?(.glow)
        XCTAssertEqual(assembly.mergeStreakBannerPresetSnapshot?.style, .glow)

        rootView.onToggleMergeStreakBannerShowMultiplierBadge?()
        XCTAssertFalse(assembly.mergeStreakBannerPresetSnapshot?.showMultiplierBadge ?? true)

        rootView.onToggleMergeStreakBannerKeepVisibleDuringCombo?()
        XCTAssertFalse(assembly.mergeStreakBannerPresetSnapshot?.keepVisibleDuringCombo ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.mergeStreakBannerPresetSnapshot, MergeStreakBannerPresetSnapshot())
        XCTAssertNil(assembly.lastMergeStreakBannerPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MergeStreakBannerPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "MergeStreakBannerPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-merge-streak-banner-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.merge_streak_banner_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10144),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastMergeStreakBannerPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectMergeStreakBannerStyle(.off))
        XCTAssertFalse(assembly.setMergeStreakBannerShowMultiplierBadge(false))
        XCTAssertFalse(assembly.setMergeStreakBannerKeepVisibleDuringCombo(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.merge_streak_banner_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.mergeStreakBannerPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetMergeStreakBannerPreset?()
        XCTAssertNil(assembly.lastMergeStreakBannerPresetError)
        XCTAssertEqual(assembly.mergeStreakBannerPresetSnapshot, MergeStreakBannerPresetSnapshot())
    }
    #endif
}
