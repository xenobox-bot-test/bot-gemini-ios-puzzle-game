import XCTest
@testable import PuzzleGameCore

final class ComboBonusBannerIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testDeterministicConsecutiveMergesShowBannerDismissAndResetSession() throws {
        let gameStore = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try gameStore.save(GameSession(board: board, bestScore: 0))

        let bannerStore = InMemoryComboBonusBannerStore()
        let assembly = PuzzleGameAppAssembly(
            gameStore: gameStore,
            comboBonusBannerStore: bannerStore,
            generator: SeededGenerator(seed: 9701)
        )
        let viewModel = assembly.gameViewModel
        XCTAssertEqual(viewModel.comboBonusBannerSnapshot, ComboBonusBannerSnapshot())
        XCTAssertFalse(viewModel.comboBonusBannerSnapshot?.hasActiveBanner ?? true)

        viewModel.send(.move(.left))
        viewModel.send(.finishAnimation)
        XCTAssertEqual(viewModel.comboSnapshot.currentCombo, 1)
        XCTAssertFalse(viewModel.comboBonusBannerSnapshot?.hasActiveBanner ?? true)

        viewModel.send(.move(.up))
        viewModel.send(.finishAnimation)
        XCTAssertGreaterThanOrEqual(viewModel.comboSnapshot.currentCombo, 2)
        XCTAssertEqual(viewModel.comboBonusBannerSnapshot?.activeComboCount, viewModel.comboSnapshot.currentCombo)
        XCTAssertEqual(viewModel.comboBonusBannerSnapshot?.bestComboCount, viewModel.comboSnapshot.currentCombo)
        XCTAssertEqual(viewModel.comboBonusBannerSnapshot?.bonusPoints, viewModel.comboSnapshot.currentCombo * 10)
        XCTAssertTrue(viewModel.comboBonusBannerSnapshot?.hasActiveBanner ?? false)

        let bestCombo = viewModel.comboBonusBannerSnapshot?.bestComboCount ?? 0
        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.comboBonusBannerSnapshot)
        XCTAssertNil(rootView.comboBonusBannerError)
        _ = rootView.body

        rootView.onDismissComboBonusBanner?()
        XCTAssertFalse(assembly.comboBonusBannerSnapshot?.hasActiveBanner ?? true)
        XCTAssertEqual(assembly.comboBonusBannerSnapshot?.bestComboCount, bestCombo)

        viewModel.send(.startNewGame)
        XCTAssertEqual(assembly.comboBonusBannerSnapshot?.activeComboCount, 0)
        XCTAssertEqual(assembly.comboBonusBannerSnapshot?.bonusPoints, 0)
        XCTAssertEqual(assembly.comboBonusBannerSnapshot?.bestComboCount, bestCombo)
        XCTAssertFalse(assembly.comboBonusBannerSnapshot?.hasActiveBanner ?? true)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.comboBonusBannerSnapshot, ComboBonusBannerSnapshot())
        XCTAssertNil(assembly.lastComboBonusBannerError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAcrossMovesAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ComboBonusBannerIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "ComboBonusBannerIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-combo-bonus".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.combo_bonus_banner.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 9702),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastComboBonusBannerError, .corruptedData)

        let viewModel = assembly.gameViewModel
        viewModel.send(.startNewGame)
        for direction in [MoveDirection.left, .right, .up, .down] {
            viewModel.send(.move(direction))
            viewModel.send(.finishAnimation)
        }
        XCTAssertEqual(assembly.lastComboBonusBannerError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.combo_bonus_banner.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.comboBonusBannerError, .corruptedData)
        _ = rootView.body

        XCTAssertFalse(assembly.dismissComboBonusBanner())
        XCTAssertEqual(assembly.lastComboBonusBannerError, .corruptedData)

        rootView.onResetComboBonusBanner?()
        XCTAssertNil(assembly.lastComboBonusBannerError)
        XCTAssertEqual(assembly.comboBonusBannerSnapshot, ComboBonusBannerSnapshot())
    }
    #endif
}
