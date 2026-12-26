import XCTest
@testable import PuzzleGameCore

final class CornerBadgeStyleIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCornerBadgeStyleHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            cornerBadgeStyleStore: InMemoryCornerBadgeStyleStore(),
            generator: SeededGenerator(seed: 10101)
        )
        XCTAssertEqual(assembly.cornerBadgeStyleSnapshot, CornerBadgeStyleSnapshot())

        XCTAssertTrue(assembly.selectCornerBadgeVariant(.ribbon))
        XCTAssertEqual(assembly.cornerBadgeStyleSnapshot?.variant, .ribbon)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.cornerBadgeStyleSnapshot)
        XCTAssertNil(rootView.cornerBadgeStyleError)
        _ = rootView.body

        rootView.onSelectCornerBadgeVariant?(.minimal)
        XCTAssertEqual(assembly.cornerBadgeStyleSnapshot?.variant, .minimal)

        rootView.onToggleCornerBadgeMultiplierText?()
        XCTAssertFalse(assembly.cornerBadgeStyleSnapshot?.showMultiplierText ?? true)

        rootView.onToggleCornerBadgePulseOnNewBest?()
        XCTAssertTrue(assembly.cornerBadgeStyleSnapshot?.pulseOnNewBest ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.cornerBadgeStyleSnapshot, CornerBadgeStyleSnapshot())
        XCTAssertNil(assembly.lastCornerBadgeStyleError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("CornerBadgeStyleIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "CornerBadgeStyleIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-corner-badge-style".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.corner_badge_style.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10102),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastCornerBadgeStyleError, .corruptedData)

        XCTAssertFalse(assembly.selectCornerBadgeVariant(.hidden))
        XCTAssertFalse(assembly.setCornerBadgeShowMultiplierText(false))
        XCTAssertFalse(assembly.setCornerBadgePulseOnNewBest(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.corner_badge_style.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.cornerBadgeStyleError, .corruptedData)
        _ = rootView.body

        rootView.onResetCornerBadgeStyle?()
        XCTAssertNil(assembly.lastCornerBadgeStyleError)
        XCTAssertEqual(assembly.cornerBadgeStyleSnapshot, CornerBadgeStyleSnapshot())
    }
    #endif
}
