import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class SoundAndHapticsProfileIntegrationTests: XCTestCase {
    func testViewModelChangesPresetTogglesMuteAndValidatesVolume() {
        let gameStore = InMemoryGameStateStore()
        let coordinator = PuzzleGameCoordinator(store: gameStore, generator: SeededGenerator(seed: 401))
        let profileStore = InMemorySoundAndHapticsProfileStore()
        let profileController = SoundAndHapticsProfileController(store: profileStore)

        let viewModel = PuzzleGameViewModel(
            coordinator: coordinator,
            soundHapticsProfileController: profileController
        )

        viewModel.selectFeedbackPreset(.arcade)
        XCTAssertEqual(viewModel.soundHapticsProfileSnapshot?.preset, .arcade)
        XCTAssertEqual(viewModel.soundHapticsProfileSnapshot?.hapticIntensity, .strong)
        XCTAssertNil(viewModel.lastSoundHapticsProfileError)

        viewModel.toggleFeedbackMute()
        XCTAssertEqual(viewModel.soundHapticsProfileSnapshot?.masterMuted, true)
        XCTAssertEqual(viewModel.soundHapticsProfileSnapshot?.effectiveSfxVolume, 0.0)

        XCTAssertFalse(viewModel.updateFeedbackSfxVolume(1.5))
        XCTAssertEqual(viewModel.lastSoundHapticsProfileError, .invalidVolumeRange)

        let rootView = PuzzleGameScreen(viewModel: viewModel).makeRootView()
        XCTAssertTrue(rootView.shouldShowSoundHapticsProfileCard)
        XCTAssertTrue(rootView.shouldShowSoundHapticsProfileError)

        viewModel.resetSoundAndHapticsProfile()
        XCTAssertEqual(viewModel.soundHapticsProfileSnapshot?.preset, .classic)
        XCTAssertEqual(viewModel.soundHapticsProfileSnapshot?.masterMuted, false)
        XCTAssertNil(viewModel.lastSoundHapticsProfileError)
    }

    func testFileBackedAssemblyPersistsProfileAndRecoversFromCorruptedStore() {
        let suiteName = "SoundAndHapticsProfileIntegrationTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-sound-haptics-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let profileKey = "test.sound_haptics_profile.v1"
        let firstAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 402),
            userDefaults: defaults,
            soundHapticsProfileKey: profileKey
        )
        firstAssembly.selectFeedbackPreset(.minimal)
        XCTAssertEqual(firstAssembly.soundHapticsProfileSnapshot?.preset, .minimal)

        let secondAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 402),
            userDefaults: defaults,
            soundHapticsProfileKey: profileKey
        )
        XCTAssertEqual(secondAssembly.soundHapticsProfileSnapshot?.preset, .minimal)

        secondAssembly.resetAllPlayerProgress()
        XCTAssertEqual(secondAssembly.soundHapticsProfileSnapshot?.preset, .classic)

        defaults.set(Data("corrupted".utf8), forKey: profileKey)
        let brokenAssembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 402),
            userDefaults: defaults,
            soundHapticsProfileKey: profileKey
        )
        XCTAssertEqual(brokenAssembly.lastSoundHapticsProfileError, .corruptedData)

        let brokenRootView = brokenAssembly.makeScreen().makeRootView()
        XCTAssertTrue(brokenRootView.shouldShowSoundHapticsProfileError)

        brokenAssembly.resetSoundAndHapticsProfile()
        XCTAssertNil(brokenAssembly.lastSoundHapticsProfileError)
    }
}
#endif
