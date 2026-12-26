import XCTest
@testable import PuzzleGameCore

final class QuickRestartGuardIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testQuickRestartGuardHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            quickRestartGuardStore: InMemoryQuickRestartGuardStore(),
            generator: SeededGenerator(seed: 10021)
        )
        XCTAssertEqual(assembly.quickRestartGuardSnapshot, QuickRestartGuardSnapshot())

        XCTAssertTrue(assembly.recordPreventedQuickRestart())
        XCTAssertEqual(assembly.quickRestartGuardSnapshot?.preventedRestartsCount, 1)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.quickRestartGuardSnapshot)
        XCTAssertNil(rootView.quickRestartGuardError)
        _ = rootView.body

        rootView.onSelectQuickRestartGuardThreshold?(512)
        XCTAssertEqual(assembly.quickRestartGuardSnapshot?.minimumScoreThreshold, 512)

        rootView.onToggleQuickRestartGuardEnabled?()
        XCTAssertFalse(assembly.quickRestartGuardSnapshot?.isEnabled ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.quickRestartGuardSnapshot, QuickRestartGuardSnapshot())
        XCTAssertNil(assembly.lastQuickRestartGuardError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("QuickRestartGuardIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "QuickRestartGuardIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-quick-restart-guard".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.quick_restart_guard.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10022),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastQuickRestartGuardError, .corruptedData)

        XCTAssertFalse(assembly.setQuickRestartGuardEnabled(false))
        XCTAssertFalse(assembly.setQuickRestartGuardMinimumScoreThreshold(1024))
        XCTAssertFalse(assembly.recordPreventedQuickRestart())
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.quick_restart_guard.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.quickRestartGuardError, .corruptedData)
        _ = rootView.body

        rootView.onResetQuickRestartGuard?()
        XCTAssertNil(assembly.lastQuickRestartGuardError)
        XCTAssertEqual(assembly.quickRestartGuardSnapshot, QuickRestartGuardSnapshot())
    }
    #endif
}
