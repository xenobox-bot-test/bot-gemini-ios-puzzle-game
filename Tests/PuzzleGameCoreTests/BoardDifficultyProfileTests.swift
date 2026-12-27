import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardDifficultyProfileTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.board.difficulty.profile.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testPresetsCustomTuningAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_difficulty_profile.v1"
        let store = UserDefaultsBoardDifficultyProfileStore(userDefaults: defaults, key: key)
        let controller = BoardDifficultyProfileController(store: store)

        XCTAssertEqual(controller.snapshot.preset, .standard)
        XCTAssertFalse(controller.snapshot.isCustom)

        XCTAssertTrue(controller.selectPreset(.challenging))
        XCTAssertEqual(controller.snapshot.spawnFourChancePercent, 20)
        XCTAssertEqual(controller.snapshot.undoAllowance, 2)
        XCTAssertEqual(controller.snapshot.targetTile, 4096)

        XCTAssertTrue(controller.updateSpawnFourChance(percent: 15))
        XCTAssertTrue(controller.updateUndoAllowance(4))
        XCTAssertTrue(controller.updateTargetTile(2048))
        XCTAssertTrue(controller.snapshot.isCustom)

        let reloaded = BoardDifficultyProfileController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, BoardDifficultyProfileSnapshot(preset: .standard))
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationAndCorruptedDataProtection() throws {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_difficulty_profile.corrupt.v1"
        let broken = Data("corrupt".utf8)
        defaults.set(broken, forKey: key)

        let store = UserDefaultsBoardDifficultyProfileStore(userDefaults: defaults, key: key)
        let controller = BoardDifficultyProfileController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.selectPreset(.expert))
        XCTAssertFalse(controller.updateSpawnFourChance(percent: 10))
        XCTAssertFalse(controller.updateUndoAllowance(3))
        XCTAssertFalse(controller.updateTargetTile(1024))
        XCTAssertEqual(defaults.data(forKey: key), broken)

        let invalidSnapshot = BoardDifficultyProfileSnapshot(
            preset: .standard,
            spawnFourChancePercent: 99,
            undoAllowance: 5,
            targetTile: 2048
        )
        let invalidData = try JSONEncoder().encode(invalidSnapshot)
        defaults.set(invalidData, forKey: key)
        let invalidController = BoardDifficultyProfileController(store: store)
        XCTAssertEqual(invalidController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), invalidData)

        invalidController.reset()
        XCTAssertNil(invalidController.lastError)
        XCTAssertFalse(invalidController.updateSpawnFourChance(percent: 51))
        XCTAssertEqual(invalidController.lastError, .invalidSpawnRate)
        XCTAssertFalse(invalidController.updateUndoAllowance(-1))
        XCTAssertEqual(invalidController.lastError, .invalidUndoAllowance)
        XCTAssertFalse(invalidController.updateTargetTile(1000))
        XCTAssertEqual(invalidController.lastError, .invalidTargetTile)
    }

    func testNoOpActionsSkipSaveAndPreserveLastError() {
        final class CountingStore: BoardDifficultyProfileStore {
            var stored: BoardDifficultyProfileSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> BoardDifficultyProfileSnapshot? {
                stored
            }

            func save(_ snapshot: BoardDifficultyProfileSnapshot) throws {
                saveCalls += 1
                if let saveError {
                    throw saveError
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
                saveError = nil
            }
        }

        let store = CountingStore()
        let controller = BoardDifficultyProfileController(store: store)
        XCTAssertFalse(controller.selectPreset(.standard))
        XCTAssertEqual(store.saveCalls, 0)

        store.saveError = BoardDifficultyProfileError.saveFailed
        XCTAssertFalse(controller.selectPreset(.expert))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = nil
        XCTAssertFalse(controller.selectPreset(.standard))
        XCTAssertFalse(controller.updateSpawnFourChance(percent: 10))
        XCTAssertFalse(controller.updateUndoAllowance(5))
        XCTAssertFalse(controller.updateTargetTile(2048))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.selectPreset(.relaxed))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        var selected: BoardDifficultyPreset?
        let presetCard = BoardDifficultyProfileCardView(
            snapshot: BoardDifficultyProfileSnapshot(preset: .standard),
            onSelectPreset: { selected = $0 }
        )
        XCTAssertEqual(presetCard.visualState, .preset)
        presetCard.onSelectPreset?(.expert)
        XCTAssertEqual(selected, .expert)
        _ = presetCard.body

        let customCard = BoardDifficultyProfileCardView(
            snapshot: BoardDifficultyProfileSnapshot(
                preset: .standard,
                spawnFourChancePercent: 18,
                undoAllowance: 3,
                targetTile: 4096
            )
        )
        XCTAssertEqual(customCard.visualState, .custom)
        _ = customCard.body

        let banner = BoardDifficultyProfileErrorBannerView(error: .invalidTargetTile, onReset: {})
        _ = banner.body
    }
    #endif
}
