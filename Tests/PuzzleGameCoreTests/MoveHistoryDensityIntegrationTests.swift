import XCTest
@testable import PuzzleGameCore

final class MoveHistoryDensityIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testMoveHistoryDensityHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            moveHistoryDensityStore: InMemoryMoveHistoryDensityStore(),
            generator: SeededGenerator(seed: 10113)
        )
        XCTAssertEqual(assembly.moveHistoryDensitySnapshot, MoveHistoryDensitySnapshot())

        XCTAssertTrue(assembly.selectMoveHistoryLayoutMode(.detailed))
        XCTAssertEqual(assembly.moveHistoryDensitySnapshot?.layoutMode, .detailed)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.moveHistoryDensitySnapshot)
        XCTAssertNil(rootView.moveHistoryDensityError)
        _ = rootView.body

        rootView.onSelectMoveHistoryLayoutMode?(.compact)
        XCTAssertEqual(assembly.moveHistoryDensitySnapshot?.layoutMode, .compact)

        rootView.onSelectMoveHistoryMaxEntries?(20)
        XCTAssertEqual(assembly.moveHistoryDensitySnapshot?.maxVisibleEntries, 20)

        rootView.onToggleMoveHistoryDirectionArrows?()
        XCTAssertFalse(assembly.moveHistoryDensitySnapshot?.showDirectionArrows ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.moveHistoryDensitySnapshot, MoveHistoryDensitySnapshot())
        XCTAssertNil(assembly.lastMoveHistoryDensityError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MoveHistoryDensityIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "MoveHistoryDensityIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-move-history-density".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.move_history_density.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10114),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastMoveHistoryDensityError, .corruptedData)

        XCTAssertFalse(assembly.selectMoveHistoryLayoutMode(.compact))
        XCTAssertFalse(assembly.selectMoveHistoryMaxVisibleEntries(50))
        XCTAssertFalse(assembly.setMoveHistoryShowDirectionArrows(false))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.move_history_density.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.moveHistoryDensityError, .corruptedData)
        _ = rootView.body

        rootView.onResetMoveHistoryDensity?()
        XCTAssertNil(assembly.lastMoveHistoryDensityError)
        XCTAssertEqual(assembly.moveHistoryDensitySnapshot, MoveHistoryDensitySnapshot())
    }
    #endif
}
