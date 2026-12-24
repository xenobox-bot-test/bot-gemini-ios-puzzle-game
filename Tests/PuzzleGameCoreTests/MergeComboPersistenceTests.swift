import Foundation
import XCTest
@testable import PuzzleGameCore

final class MergeComboPersistenceTests: XCTestCase {
    func testLegacyV1PayloadWithoutComboSnapshotDecodesAndRestoresCleanly() throws {
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let boardJSON = String(data: try JSONEncoder().encode(board), encoding: .utf8)!
        let legacyJSON = "{\"schemaVersion\":1,\"board\":\(boardJSON),\"bestScore\":4,\"selectedSize\":4}"
        let store = InMemoryGameStateStore()
        store.storeRawData(Data(legacyJSON.utf8))

        let persisted = try store.loadPersistedState()
        XCTAssertNotNil(persisted)
        XCTAssertNil(persisted?.comboSnapshot)

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 11))
        XCTAssertNil(coordinator.lastRestoreError)
        XCTAssertEqual(coordinator.comboSnapshot, MergeComboSnapshot())
    }

    func testInMemoryStoreRoundTripsComboSnapshot() throws {
        let board = GameBoard(cells: [
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 8)
        let session = GameSession(board: board, bestScore: 8)
        let combo = MergeComboSnapshot(
            currentCombo: 3,
            bestCombo: 5,
            totalMoves: 12,
            totalMerges: 7,
            lastScoreGained: 16
        )
        let store = InMemoryGameStateStore()

        try store.save(session, comboSnapshot: combo)
        let restored = try store.loadPersistedState()

        XCTAssertEqual(restored?.comboSnapshot, combo)
        XCTAssertEqual(try restored?.makeSession().currentScore, 8)
    }

    func testFileStoreRoundTripsComboSnapshotAcrossInstances() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let fileURL = tempDir.appendingPathComponent("game-state.json")

        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let session = GameSession(board: board, bestScore: 12)
        let combo = MergeComboSnapshot(
            currentCombo: 2,
            bestCombo: 4,
            totalMoves: 9,
            totalMerges: 5,
            lastScoreGained: 8
        )

        let writer = FileGameStateStore(fileURL: fileURL)
        try writer.save(session, comboSnapshot: combo)

        let reader = FileGameStateStore(fileURL: fileURL)
        let restored = try reader.loadPersistedState()
        XCTAssertEqual(restored?.comboSnapshot, combo)
    }

    func testCoordinatorPersistsAndRestoresComboAcrossRestart() {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [4, 4, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try? store.save(GameSession(board: board, bestScore: 0))

        let first = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 42))
        _ = first.submit(.left)
        let savedCombo = first.comboSnapshot
        XCTAssertEqual(savedCombo.currentCombo, 1)
        XCTAssertEqual(savedCombo.totalMoves, 1)
        XCTAssertEqual(savedCombo.totalMerges, 2)

        let restarted = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 99))
        XCTAssertNil(restarted.lastRestoreError)
        XCTAssertEqual(restarted.comboSnapshot, savedCombo)
        XCTAssertEqual(restarted.currentRootState.comboSnapshot, savedCombo)
    }

    func testCoordinatorPersistsResetComboAfterNewGameAndSizeChange() {
        let store = InMemoryGameStateStore()
        let board = GameBoard(cells: [
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        try? store.save(GameSession(board: board, bestScore: 0))

        let first = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 42))
        _ = first.submit(.left)
        XCTAssertEqual(first.comboSnapshot.totalMoves, 1)

        first.startNewGame()
        let afterNewGame = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 43))
        XCTAssertEqual(afterNewGame.comboSnapshot, MergeComboSnapshot())

        _ = afterNewGame.submit(.left)
        afterNewGame.changeBoardSize(.fiveByFive)
        let afterResize = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 44))
        XCTAssertEqual(afterResize.comboSnapshot, MergeComboSnapshot())
    }

    func testPersistedNegativeComboValuesClampSafelyOnDecode() throws {
        let board = GameBoard(cells: [
            [2, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let boardJSON = String(data: try JSONEncoder().encode(board), encoding: .utf8)!
        let json = "{\"schemaVersion\":1,\"board\":\(boardJSON),\"bestScore\":2,\"selectedSize\":4,\"comboSnapshot\":{\"currentCombo\":-3,\"bestCombo\":-1,\"totalMoves\":-5,\"totalMerges\":-2,\"lastScoreGained\":-10}}"
        let store = InMemoryGameStateStore()
        store.storeRawData(Data(json.utf8))

        let restored = try store.loadPersistedState()
        XCTAssertEqual(restored?.comboSnapshot, MergeComboSnapshot())
    }

    func testCorruptedComboSnapshotTypePreservesGameSession() throws {
        let board = GameBoard(cells: [
            [8, 4, 0, 0],
            [2, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 64)
        let boardJSON = String(data: try JSONEncoder().encode(board), encoding: .utf8)!
        let json = "{\"schemaVersion\":1,\"board\":\(boardJSON),\"bestScore\":128,\"selectedSize\":4,\"comboSnapshot\":\"corrupted\"}"
        let store = InMemoryGameStateStore()
        store.storeRawData(Data(json.utf8))

        let persisted = try store.loadPersistedState()
        XCTAssertNotNil(persisted)
        XCTAssertNil(persisted?.comboSnapshot)

        let coordinator = PuzzleGameCoordinator(store: store, generator: SeededGenerator(seed: 7))
        XCTAssertNil(coordinator.lastRestoreError)
        XCTAssertEqual(coordinator.currentSession.currentScore, 64)
        XCTAssertEqual(coordinator.currentSession.bestScore, 128)
        XCTAssertEqual(coordinator.comboSnapshot, MergeComboSnapshot())
    }

    func testIncompleteComboSnapshotPreservesFileStoredSession() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let fileURL = tempDir.appendingPathComponent("game-state.json")

        let board = GameBoard(cells: [
            [16, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ], score: 32)
        let boardJSON = String(data: try JSONEncoder().encode(board), encoding: .utf8)!
        let json = "{\"schemaVersion\":1,\"board\":\(boardJSON),\"bestScore\":96,\"selectedSize\":4,\"comboSnapshot\":{\"currentCombo\":2}}"
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        try Data(json.utf8).write(to: fileURL)

        let store = FileGameStateStore(fileURL: fileURL)
        let persisted = try store.loadPersistedState()
        XCTAssertEqual(try persisted?.makeSession().currentScore, 32)
        XCTAssertEqual(persisted?.bestScore, 96)
        XCTAssertNil(persisted?.comboSnapshot)
    }

    func testCorruptedCoreFieldsStillThrowCorruptedData() {
        let json = "{\"schemaVersion\":1,\"board\":\"invalid\",\"bestScore\":10,\"selectedSize\":4,\"comboSnapshot\":null}"
        let store = InMemoryGameStateStore()
        store.storeRawData(Data(json.utf8))

        XCTAssertThrowsError(try store.loadPersistedState()) { error in
            XCTAssertEqual(error as? GamePersistenceError, .corruptedData)
        }
    }
}
