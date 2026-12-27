import Foundation
import XCTest
@testable import PuzzleGameCore

final class MoveComboHistoryLogTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.move.combo.history.log.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testRecordCapRemoveAndPersistenceRoundTrip() {
        let defaults = makeIsolatedDefaults()
        let key = "test.move_combo_history_log.v1"
        let store = UserDefaultsMoveComboHistoryLogStore(userDefaults: defaults, key: key)
        let controller = MoveComboHistoryLogController(store: store, maxEntries: 2)

        XCTAssertTrue(controller.recordCombo(id: "c1", comboLength: 3, bonusPoints: 120, highestTile: 64))
        XCTAssertTrue(controller.recordCombo(id: "c2", comboLength: 5, bonusPoints: 300, highestTile: 256))
        XCTAssertTrue(controller.recordCombo(id: "c3", comboLength: 4, bonusPoints: 200, highestTile: 128))
        XCTAssertEqual(controller.snapshot.entries.map(\.id), ["c3", "c2"])
        XCTAssertEqual(controller.snapshot.bestComboLength, 5)
        XCTAssertEqual(controller.snapshot.totalBonusPoints, 500)

        let reloaded = MoveComboHistoryLogController(store: store, maxEntries: 2)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        XCTAssertTrue(reloaded.removeEntry(id: "c3"))
        XCTAssertEqual(reloaded.snapshot.entries.map(\.id), ["c2"])

        reloaded.reset()
        XCTAssertTrue(reloaded.snapshot.isEmpty)
        XCTAssertNil(reloaded.lastError)
    }

    func testValidationDuplicateOverflowAndCorruptedDataProtection() throws {
        let defaults = makeIsolatedDefaults()
        let key = "test.move_combo_history_log.corrupt.v1"
        let broken = Data("corrupt".utf8)
        defaults.set(broken, forKey: key)

        let store = UserDefaultsMoveComboHistoryLogStore(userDefaults: defaults, key: key)
        let controller = MoveComboHistoryLogController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.recordCombo(id: "c1", comboLength: 2, bonusPoints: 50, highestTile: 4))
        XCTAssertFalse(controller.removeEntry(id: "c1"))
        XCTAssertEqual(defaults.data(forKey: key), broken)

        let dupSnapshot = MoveComboHistoryLogSnapshot(entries: [
            MoveComboHistoryEntry(id: "dup", comboLength: 2, bonusPoints: 50, highestTile: 4),
            MoveComboHistoryEntry(id: "dup", comboLength: 3, bonusPoints: 80, highestTile: 8)
        ])
        let dupData = try JSONEncoder().encode(dupSnapshot)
        defaults.set(dupData, forKey: key)
        let dupController = MoveComboHistoryLogController(store: store)
        XCTAssertEqual(dupController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), dupData)

        let overflowSnapshot = MoveComboHistoryLogSnapshot(entries: [
            MoveComboHistoryEntry(id: "o1", comboLength: 2, bonusPoints: Int.max - 5, highestTile: 16),
            MoveComboHistoryEntry(id: "o2", comboLength: 3, bonusPoints: 100, highestTile: 32)
        ])
        XCTAssertEqual(overflowSnapshot.totalBonusPoints, Int.max)

        dupController.reset()
        XCTAssertNil(dupController.lastError)
        XCTAssertFalse(dupController.recordCombo(id: "c1", comboLength: 1, bonusPoints: 10, highestTile: 4))
        XCTAssertEqual(dupController.lastError, .invalidComboLength)
        XCTAssertFalse(dupController.recordCombo(id: "c1", comboLength: 2, bonusPoints: -1, highestTile: 4))
        XCTAssertEqual(dupController.lastError, .invalidBonusPoints)
        XCTAssertFalse(dupController.recordCombo(id: "c1", comboLength: 2, bonusPoints: 10, highestTile: 1))
        XCTAssertEqual(dupController.lastError, .invalidHighestTile)
        XCTAssertTrue(dupController.recordCombo(id: "c1", comboLength: 2, bonusPoints: 10, highestTile: 4))
        XCTAssertFalse(dupController.recordCombo(id: "c1", comboLength: 3, bonusPoints: 20, highestTile: 8))
        XCTAssertEqual(dupController.lastError, .duplicateID)
    }

    func testNoOpRemoveSkipsSaveAndPreservesLastError() {
        final class CountingStore: MoveComboHistoryLogStore {
            var stored: MoveComboHistoryLogSnapshot?
            var saveCalls = 0
            var saveError: Error?

            func load() throws -> MoveComboHistoryLogSnapshot? {
                stored
            }

            func save(_ snapshot: MoveComboHistoryLogSnapshot) throws {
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
        let controller = MoveComboHistoryLogController(store: store)
        XCTAssertTrue(controller.recordCombo(id: "c1", comboLength: 3, bonusPoints: 90, highestTile: 32))
        XCTAssertEqual(store.saveCalls, 1)

        store.saveError = MoveComboHistoryLogError.saveFailed
        XCTAssertFalse(controller.recordCombo(id: "c2", comboLength: 4, bonusPoints: 120, highestTile: 64))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, 2)

        store.saveError = nil
        XCTAssertFalse(controller.removeEntry(id: "missing"))
        XCTAssertEqual(store.saveCalls, 2)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.removeEntry(id: "c1"))
        XCTAssertEqual(store.saveCalls, 3)
        XCTAssertNil(controller.lastError)
    }

    func testBlankAndWhitespaceDuplicateIDsAreRejectedWithoutSaving() throws {
        final class CountingStore: MoveComboHistoryLogStore {
            var stored: MoveComboHistoryLogSnapshot?
            var saveCalls = 0

            func load() throws -> MoveComboHistoryLogSnapshot? {
                stored
            }

            func save(_ snapshot: MoveComboHistoryLogSnapshot) throws {
                saveCalls += 1
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let store = CountingStore()
        let controller = MoveComboHistoryLogController(store: store)
        XCTAssertFalse(controller.recordCombo(id: "   ", comboLength: 3, bonusPoints: 100, highestTile: 32))
        XCTAssertEqual(controller.lastError, .invalidID)
        XCTAssertEqual(store.saveCalls, 0)

        XCTAssertTrue(controller.recordCombo(id: " c1 ", comboLength: 3, bonusPoints: 100, highestTile: 32))
        XCTAssertEqual(controller.snapshot.entries.first?.id, "c1")
        XCTAssertEqual(store.saveCalls, 1)

        XCTAssertFalse(controller.recordCombo(id: "c1", comboLength: 4, bonusPoints: 150, highestTile: 64))
        XCTAssertEqual(controller.lastError, .duplicateID)
        XCTAssertEqual(store.saveCalls, 1)

        let defaults = makeIsolatedDefaults()
        let key = "test.move_combo_history_log.blank_id.v1"
        let blankSnapshot = MoveComboHistoryLogSnapshot(entries: [
            MoveComboHistoryEntry(id: "  ", comboLength: 2, bonusPoints: 40, highestTile: 8)
        ])
        let blankData = try JSONEncoder().encode(blankSnapshot)
        defaults.set(blankData, forKey: key)
        let loaded = MoveComboHistoryLogController(store: UserDefaultsMoveComboHistoryLogStore(userDefaults: defaults, key: key))
        XCTAssertEqual(loaded.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), blankData)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardAndErrorBannerViews() {
        let empty = MoveComboHistoryLogCardView(snapshot: MoveComboHistoryLogSnapshot())
        XCTAssertEqual(empty.visualState, .empty)
        _ = empty.body

        var removedID: String?
        let populated = MoveComboHistoryLogCardView(
            snapshot: MoveComboHistoryLogSnapshot(entries: [
                MoveComboHistoryEntry(id: "c1", comboLength: 4, bonusPoints: 160, highestTile: 128)
            ]),
            onRemove: { removedID = $0 }
        )
        XCTAssertEqual(populated.visualState, .populated)
        populated.onRemove?("c1")
        XCTAssertEqual(removedID, "c1")
        _ = populated.body

        let banner = MoveComboHistoryLogErrorBannerView(error: .duplicateID, onReset: {})
        _ = banner.body
    }
    #endif
}
