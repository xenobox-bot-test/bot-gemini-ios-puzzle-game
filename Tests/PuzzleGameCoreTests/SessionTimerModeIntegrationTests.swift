import XCTest
@testable import PuzzleGameCore

final class SessionTimerModeIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSessionTimerModeHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            sessionTimerModeStore: InMemorySessionTimerModeStore(),
            generator: SeededGenerator(seed: 10011)
        )
        XCTAssertEqual(assembly.sessionTimerModeSnapshot, SessionTimerModeSnapshot())

        XCTAssertTrue(assembly.setSessionTimerShowSeconds(false))
        XCTAssertFalse(assembly.sessionTimerModeSnapshot?.showSeconds ?? true)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.sessionTimerModeSnapshot)
        XCTAssertNil(rootView.sessionTimerModeError)
        _ = rootView.body

        rootView.onToggleSessionTimerShowSeconds?()
        XCTAssertTrue(assembly.sessionTimerModeSnapshot?.showSeconds ?? false)

        rootView.onSelectSessionTimerStyle?(.countdown)
        XCTAssertEqual(assembly.sessionTimerModeSnapshot?.style, .countdown)

        rootView.onSelectSessionTimerCountdownMinutes?(10)
        XCTAssertEqual(assembly.sessionTimerModeSnapshot?.countdownMinutes, 10)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.sessionTimerModeSnapshot, SessionTimerModeSnapshot())
        XCTAssertNil(assembly.lastSessionTimerModeError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("SessionTimerModeIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "SessionTimerModeIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-session-timer-mode".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.session_timer_mode.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10012),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastSessionTimerModeError, .corruptedData)

        XCTAssertFalse(assembly.selectSessionTimerStyle(.countdown))
        XCTAssertFalse(assembly.setSessionTimerCountdownMinutes(15))
        XCTAssertFalse(assembly.setSessionTimerShowSeconds(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.session_timer_mode.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.sessionTimerModeError, .corruptedData)
        _ = rootView.body

        rootView.onResetSessionTimerMode?()
        XCTAssertNil(assembly.lastSessionTimerModeError)
        XCTAssertEqual(assembly.sessionTimerModeSnapshot, SessionTimerModeSnapshot())
    }
    #endif
}
