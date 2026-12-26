import XCTest
@testable import PuzzleGameCore

final class MoveSoundPitchPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMoveSoundPitchPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            moveSoundPitchPresetStore: InMemoryMoveSoundPitchPresetStore(),
            generator: SeededGenerator(seed: 10123)
        )
        XCTAssertEqual(assembly.moveSoundPitchPresetSnapshot, MoveSoundPitchPresetSnapshot())

        XCTAssertTrue(assembly.selectMoveSoundPitchScale(.arcade))
        XCTAssertEqual(assembly.moveSoundPitchPresetSnapshot?.scale, .arcade)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.moveSoundPitchPresetSnapshot)
        XCTAssertNil(rootView.moveSoundPitchPresetError)
        _ = rootView.body

        rootView.onSelectMoveSoundPitchScale?(.ascending)
        XCTAssertEqual(assembly.moveSoundPitchPresetSnapshot?.scale, .ascending)

        rootView.onToggleMoveSoundPitchScaleWithCombo?()
        XCTAssertFalse(assembly.moveSoundPitchPresetSnapshot?.scaleWithCombo ?? true)

        rootView.onToggleMoveSoundPitchRespectSilentMode?()
        XCTAssertFalse(assembly.moveSoundPitchPresetSnapshot?.respectSilentMode ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.moveSoundPitchPresetSnapshot, MoveSoundPitchPresetSnapshot())
        XCTAssertNil(assembly.lastMoveSoundPitchPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MoveSoundPitchPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "MoveSoundPitchPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-move-sound-pitch".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.move_sound_pitch_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10124),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastMoveSoundPitchPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectMoveSoundPitchScale(.flat))
        XCTAssertFalse(assembly.setMoveSoundPitchScaleWithCombo(false))
        XCTAssertFalse(assembly.setMoveSoundPitchRespectSilentMode(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.move_sound_pitch_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.moveSoundPitchPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetMoveSoundPitchPreset?()
        XCTAssertNil(assembly.lastMoveSoundPitchPresetError)
        XCTAssertEqual(assembly.moveSoundPitchPresetSnapshot, MoveSoundPitchPresetSnapshot())
    }
    #endif
}
