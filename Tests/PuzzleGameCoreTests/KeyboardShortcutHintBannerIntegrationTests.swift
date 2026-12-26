import XCTest
@testable import PuzzleGameCore

final class KeyboardShortcutHintBannerIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testKeyboardShortcutHintBannerHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            keyboardShortcutHintBannerStore: InMemoryKeyboardShortcutHintBannerStore(),
            generator: SeededGenerator(seed: 10081)
        )
        XCTAssertEqual(assembly.keyboardShortcutHintBannerSnapshot, KeyboardShortcutHintBannerSnapshot())

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.keyboardShortcutHintBannerSnapshot)
        XCTAssertNil(rootView.keyboardShortcutHintBannerError)
        _ = rootView.body

        rootView.onSelectKeyboardShortcutHintLayout?(.wasd)
        XCTAssertEqual(assembly.keyboardShortcutHintBannerSnapshot?.layout, .wasd)

        rootView.onDismissKeyboardShortcutHintBanner?()
        XCTAssertFalse(assembly.keyboardShortcutHintBannerSnapshot?.isVisible ?? true)
        XCTAssertEqual(assembly.keyboardShortcutHintBannerSnapshot?.dismissedCount, 1)

        rootView.onShowKeyboardShortcutHintBanner?()
        XCTAssertTrue(assembly.keyboardShortcutHintBannerSnapshot?.isVisible ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.keyboardShortcutHintBannerSnapshot, KeyboardShortcutHintBannerSnapshot())
        XCTAssertNil(assembly.lastKeyboardShortcutHintBannerError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("KeyboardShortcutHintBannerIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "KeyboardShortcutHintBannerIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-keyboard-shortcut-hint-banner".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.keyboard_shortcut_hint_banner.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10082),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastKeyboardShortcutHintBannerError, .corruptedData)

        XCTAssertFalse(assembly.selectKeyboardShortcutHintLayout(.vim))
        XCTAssertFalse(assembly.dismissKeyboardShortcutHintBanner())
        XCTAssertFalse(assembly.showKeyboardShortcutHintBanner())
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.keyboard_shortcut_hint_banner.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.keyboardShortcutHintBannerError, .corruptedData)
        _ = rootView.body

        rootView.onResetKeyboardShortcutHintBanner?()
        XCTAssertNil(assembly.lastKeyboardShortcutHintBannerError)
        XCTAssertEqual(assembly.keyboardShortcutHintBannerSnapshot, KeyboardShortcutHintBannerSnapshot())
    }
    #endif
}
