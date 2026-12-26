import XCTest
@testable import PuzzleGameCore

final class ComboGlowStyleIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testComboGlowStyleHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            comboGlowStyleStore: InMemoryComboGlowStyleStore(),
            generator: SeededGenerator(seed: 10109)
        )
        XCTAssertEqual(assembly.comboGlowStyleSnapshot, ComboGlowStyleSnapshot())
        XCTAssertFalse(assembly.shouldGlow(forComboCount: 2))
        XCTAssertTrue(assembly.shouldGlow(forComboCount: 3))

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.comboGlowStyleSnapshot)
        XCTAssertNil(rootView.comboGlowStyleError)
        _ = rootView.body

        rootView.onSelectComboGlowMode?(.electric)
        XCTAssertEqual(assembly.comboGlowStyleSnapshot?.mode, .electric)

        rootView.onSelectComboGlowMinimumComboCount?(2)
        XCTAssertEqual(assembly.comboGlowStyleSnapshot?.minimumComboCount, 2)
        XCTAssertTrue(assembly.shouldGlow(forComboCount: 2))

        rootView.onToggleComboGlowPulseWithSound?()
        XCTAssertFalse(assembly.comboGlowStyleSnapshot?.pulseWithSound ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.comboGlowStyleSnapshot, ComboGlowStyleSnapshot())
        XCTAssertNil(assembly.lastComboGlowStyleError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ComboGlowStyleIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "ComboGlowStyleIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-combo-glow-style".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.combo_glow_style.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10110),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastComboGlowStyleError, .corruptedData)

        XCTAssertFalse(assembly.selectComboGlowMode(.off))
        XCTAssertFalse(assembly.selectComboGlowMinimumComboCount(5))
        XCTAssertFalse(assembly.setComboGlowPulseWithSound(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.combo_glow_style.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.comboGlowStyleError, .corruptedData)
        _ = rootView.body

        rootView.onResetComboGlowStyle?()
        XCTAssertNil(assembly.lastComboGlowStyleError)
        XCTAssertEqual(assembly.comboGlowStyleSnapshot, ComboGlowStyleSnapshot())
    }
    #endif
}
