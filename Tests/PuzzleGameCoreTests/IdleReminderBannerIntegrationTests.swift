import XCTest
@testable import PuzzleGameCore

final class IdleReminderBannerIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testIdleReminderBannerHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            idleReminderBannerStore: InMemoryIdleReminderBannerStore(),
            generator: SeededGenerator(seed: 10091)
        )
        XCTAssertEqual(assembly.idleReminderBannerSnapshot, IdleReminderBannerSnapshot())

        XCTAssertTrue(assembly.recordIdleReminderBannerShown())
        XCTAssertEqual(assembly.idleReminderBannerSnapshot?.shownCount, 1)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.idleReminderBannerSnapshot)
        XCTAssertNil(rootView.idleReminderBannerError)
        _ = rootView.body

        rootView.onSelectIdleReminderBannerDelay?(60)
        XCTAssertEqual(assembly.idleReminderBannerSnapshot?.delaySeconds, 60)

        rootView.onToggleIdleReminderBannerEnabled?()
        XCTAssertFalse(assembly.idleReminderBannerSnapshot?.isEnabled ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.idleReminderBannerSnapshot, IdleReminderBannerSnapshot())
        XCTAssertNil(assembly.lastIdleReminderBannerError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("IdleReminderBannerIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "IdleReminderBannerIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-idle-reminder-banner".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.idle_reminder_banner.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10092),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastIdleReminderBannerError, .corruptedData)

        XCTAssertFalse(assembly.setIdleReminderBannerEnabled(false))
        XCTAssertFalse(assembly.setIdleReminderBannerDelaySeconds(120))
        XCTAssertFalse(assembly.recordIdleReminderBannerShown())
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.idle_reminder_banner.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.idleReminderBannerError, .corruptedData)
        _ = rootView.body

        rootView.onResetIdleReminderBanner?()
        XCTAssertNil(assembly.lastIdleReminderBannerError)
        XCTAssertEqual(assembly.idleReminderBannerSnapshot, IdleReminderBannerSnapshot())
    }
    #endif
}
