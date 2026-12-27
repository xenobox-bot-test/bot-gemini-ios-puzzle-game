import Foundation
import XCTest
@testable import PuzzleGameCore

final class ComboStreakBannerTests: XCTestCase {
    func testTierMappingAndBestComboTracking() {
        XCTAssertEqual(ComboStreakTier.tier(for: 0), .none)
        XCTAssertEqual(ComboStreakTier.tier(for: 1), .none)
        XCTAssertEqual(ComboStreakTier.tier(for: 2), .double)
        XCTAssertEqual(ComboStreakTier.tier(for: 3), .triple)
        XCTAssertEqual(ComboStreakTier.tier(for: 4), .superCombo)
        XCTAssertEqual(ComboStreakTier.tier(for: 6), .legendary)

        let controller = ComboStreakController(store: InMemoryComboStreakStore())
        XCTAssertFalse(controller.recordCombo(-1))
        XCTAssertEqual(controller.lastError, .invalidComboCount)

        XCTAssertTrue(controller.recordCombo(4))
        XCTAssertEqual(controller.snapshot.activeTier, .superCombo)
        XCTAssertEqual(controller.snapshot.bestCombo, 4)
        XCTAssertEqual(controller.snapshot.totalSuperOrHigherCount, 1)
        XCTAssertNil(controller.lastError)

        controller.clearCurrentCombo()
        XCTAssertEqual(controller.snapshot.currentCombo, 0)
        XCTAssertEqual(controller.snapshot.bestCombo, 4)
        XCTAssertFalse(controller.snapshot.isHighlightVisible)
    }

    func testUserDefaultsPersistenceAndSchemaRecovery() throws {
        let suiteName = "ComboStreakBannerTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.combo_streak.v1"
        let store = UserDefaultsComboStreakStore(userDefaults: defaults, key: key)
        let first = ComboStreakController(store: store)
        XCTAssertTrue(first.recordCombo(6))

        let reloaded = ComboStreakController(store: store)
        XCTAssertEqual(reloaded.snapshot.bestCombo, 6)
        XCTAssertEqual(reloaded.snapshot.activeTier, .legendary)

        let unsupported = ComboStreakSnapshot(schemaVersion: 99, currentCombo: 2, bestCombo: 2)
        defaults.set(try JSONEncoder().encode(unsupported), forKey: key)
        let unsupportedController = ComboStreakController(store: store)
        XCTAssertEqual(unsupportedController.lastError, .unsupportedSchemaVersion(99))

        defaults.set(Data("broken".utf8), forKey: key)
        let brokenController = ComboStreakController(store: store)
        XCTAssertEqual(brokenController.lastError, .corruptedData)
        brokenController.clearError()
        XCTAssertEqual(brokenController.lastError, .corruptedData)
        XCTAssertFalse(brokenController.recordCombo(3))
        XCTAssertEqual(brokenController.lastError, .corruptedData)
        XCTAssertEqual(brokenController.snapshot.currentCombo, 0)
        XCTAssertEqual(brokenController.snapshot.bestCombo, 0)
        XCTAssertEqual(defaults.data(forKey: key), Data("broken".utf8))

        brokenController.clearCurrentCombo()
        XCTAssertEqual(brokenController.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), Data("broken".utf8))

        brokenController.reset()
        XCTAssertNil(brokenController.lastError)
        XCTAssertEqual(brokenController.snapshot.bestCombo, 0)
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveStore: ComboStreakStore {
            enum SimulatedError: Error {
                case diskFull
            }

            var shouldFail = false
            var stored: ComboStreakSnapshot?

            func load() throws -> ComboStreakSnapshot? {
                stored
            }

            func save(_ snapshot: ComboStreakSnapshot) throws {
                if shouldFail {
                    throw SimulatedError.diskFull
                }
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let store = FailingSaveStore()
        let controller = ComboStreakController(store: store)
        XCTAssertTrue(controller.recordCombo(4))
        XCTAssertEqual(controller.snapshot.currentCombo, 4)
        XCTAssertEqual(controller.snapshot.bestCombo, 4)

        store.shouldFail = true
        XCTAssertFalse(controller.recordCombo(7))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot.currentCombo, 4)
        XCTAssertEqual(controller.snapshot.bestCombo, 4)
        XCTAssertEqual(controller.snapshot.totalSuperOrHigherCount, 1)

        controller.clearCurrentCombo()
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(controller.snapshot.currentCombo, 4)
    }

    func testNoOpClearAndRecordSkipSaveAndPreserveLastError() {
        final class CountingStore: ComboStreakStore {
            var stored: ComboStreakSnapshot?
            var saveCalls = 0

            func load() throws -> ComboStreakSnapshot? {
                stored
            }

            func save(_ snapshot: ComboStreakSnapshot) throws {
                saveCalls += 1
                stored = snapshot
            }

            func clear() {
                stored = nil
            }
        }

        let store = CountingStore()
        let controller = ComboStreakController(store: store)
        XCTAssertFalse(controller.recordCombo(-1))
        XCTAssertEqual(controller.lastError, .invalidComboCount)

        controller.clearCurrentCombo()
        XCTAssertEqual(store.saveCalls, 0)
        XCTAssertEqual(controller.lastError, .invalidComboCount)

        XCTAssertFalse(controller.recordCombo(0))
        XCTAssertEqual(store.saveCalls, 0)
        XCTAssertEqual(controller.lastError, .invalidComboCount)

        XCTAssertTrue(controller.recordCombo(2))
        XCTAssertEqual(store.saveCalls, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot.currentCombo, 2)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBadgeTextFormatting() {
        let activeBadge = ComboStreakBadgeView(snapshot: ComboStreakSnapshot(currentCombo: 3, bestCombo: 5))
        XCTAssertEqual(activeBadge.badgeText, "Triple Combo x3")

        let idleBadge = ComboStreakBadgeView(snapshot: ComboStreakSnapshot(currentCombo: 0, bestCombo: 5))
        XCTAssertEqual(idleBadge.badgeText, "Best x5")
    }
    #endif
}
