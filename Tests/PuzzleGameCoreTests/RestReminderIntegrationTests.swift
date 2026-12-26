import Foundation
import XCTest
@testable import PuzzleGameCore

final class RestReminderIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-rest-reminder-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }

    @available(macOS 11.0, iOS 14.0, *)
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.rest.reminder.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testAssemblyViewModelAndRootViewWireRestReminderLifecycle() {
        let assembly = PuzzleGameAppAssembly(generator: SeededGenerator(seed: 101))
        XCTAssertTrue(assembly.setRestReminderEnabled(true))
        XCTAssertTrue(assembly.selectRestReminderInterval(.fifteenMinutes))
        XCTAssertTrue(assembly.recordRestReminderPlayDuration(900))
        XCTAssertEqual(assembly.restReminderSnapshot?.isReminderDue, true)
        XCTAssertNil(assembly.lastRestReminderError)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.restReminderSnapshot?.breaksTaken, 0)
        XCTAssertEqual(rootView.activeStoreErrorCount, 0)
        XCTAssertNotNil(rootView.onAcknowledgeRestReminderBreak)

        rootView.onAcknowledgeRestReminderBreak?()
        XCTAssertEqual(assembly.restReminderSnapshot?.breaksTaken, 1)
        XCTAssertEqual(assembly.restReminderSnapshot?.continuousPlaySeconds, 0)

        XCTAssertFalse(assembly.recordRestReminderPlayDuration(0))
        XCTAssertEqual(assembly.lastRestReminderError, .invalidDuration)
        let errorRootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(errorRootView.activeStoreErrorCount, 1)
        XCTAssertEqual(errorRootView.restReminderError, .invalidDuration)

        assembly.resetAllPlayerProgress()
        let resetRootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(resetRootView.activeStoreErrorCount, 0)
        XCTAssertEqual(resetRootView.restReminderSnapshot, RestReminderSnapshot())
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testMakeFileBackedSurfacesCorruptedRestReminderAndClearsOnResetCallback() throws {
        let tempDir = try makeTempDirectory()
        let defaults = makeIsolatedDefaults()
        defaults.set(Data("corrupted-json".utf8), forKey: "puzzle_game.rest_reminder.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 102),
            userDefaults: defaults
        )
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.restReminderError, .corruptedData)
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertNotNil(rootView.onResetRestReminder)

        rootView.onResetRestReminder?()
        let recovered = assembly.makeScreen().makeRootView()
        XCTAssertNil(recovered.restReminderError)
        XCTAssertEqual(recovered.activeStoreErrorCount, 0)
    }
    #endif
}
