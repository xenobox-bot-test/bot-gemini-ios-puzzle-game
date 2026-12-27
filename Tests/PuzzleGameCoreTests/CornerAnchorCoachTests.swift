import Foundation
import XCTest
@testable import PuzzleGameCore

final class CornerAnchorCoachTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.corner.anchor.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testSelectCornerRecordPersistAndReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.corner_anchor.v1"
        let store = UserDefaultsCornerAnchorStore(userDefaults: defaults, key: key)
        let controller = CornerAnchorController(store: store)

        XCTAssertEqual(controller.snapshot.preferredCorner, .bottomLeft)
        XCTAssertTrue(controller.selectPreferredCorner(.topRight))
        XCTAssertTrue(controller.recordCheck(isHighestTileAnchored: true))
        XCTAssertTrue(controller.recordCheck(isHighestTileAnchored: true))
        XCTAssertTrue(controller.recordCheck(isHighestTileAnchored: false))
        XCTAssertEqual(controller.snapshot.totalChecks, 3)
        XCTAssertEqual(controller.snapshot.anchoredCount, 2)
        XCTAssertEqual(controller.snapshot.anchorPercentage, 67)

        let reloaded = CornerAnchorController(store: store)
        XCTAssertEqual(reloaded.snapshot.preferredCorner, .topRight)
        XCTAssertEqual(reloaded.snapshot.totalChecks, 3)

        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot.totalChecks, 0)
        XCTAssertEqual(reloaded.snapshot.preferredCorner, .bottomLeft)
        XCTAssertNil(reloaded.lastError)
    }

    func testCorruptedDataErrorAndRecovery() {
        let defaults = makeIsolatedDefaults()
        let key = "test.corner_anchor.corrupt.v1"
        defaults.set(Data("broken".utf8), forKey: key)

        let store = UserDefaultsCornerAnchorStore(userDefaults: defaults, key: key)
        let controller = CornerAnchorController(store: store)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.selectPreferredCorner(.topRight))
        XCTAssertFalse(controller.recordCheck(isHighestTileAnchored: true))
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertEqual(defaults.data(forKey: key), Data("broken".utf8))

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertNil(defaults.data(forKey: key))
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveCornerAnchorStore: CornerAnchorStore {
            private(set) var clearCount = 0
            var errorToThrow: Error = CornerAnchorError.saveFailed
            private let snapshot = CornerAnchorSnapshot()

            func load() throws -> CornerAnchorSnapshot {
                snapshot
            }

            func save(_ snapshot: CornerAnchorSnapshot) throws {
                throw errorToThrow
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveCornerAnchorStore()
        let controller = CornerAnchorController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectPreferredCorner(.topRight))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        store.errorToThrow = NSError(domain: "CornerAnchorCoachTests", code: 1)
        XCTAssertFalse(controller.recordCheck(isHighestTileAnchored: true))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, CornerAnchorSnapshot())
    }

    func testNoOpSelectPreferredCornerSkipsSaveAndPreservesLastError() {
        final class CountingCornerAnchorStore: CornerAnchorStore {
            var stored = CornerAnchorSnapshot()
            var saveCount = 0
            var shouldThrowOnSave = false

            func load() throws -> CornerAnchorSnapshot {
                stored
            }

            func save(_ snapshot: CornerAnchorSnapshot) throws {
                saveCount += 1
                if shouldThrowOnSave {
                    throw CornerAnchorError.saveFailed
                }
                stored = snapshot
            }

            func clear() {
                stored = CornerAnchorSnapshot()
                shouldThrowOnSave = false
            }
        }

        let store = CountingCornerAnchorStore()
        let controller = CornerAnchorController(store: store)
        XCTAssertEqual(controller.snapshot.preferredCorner, .bottomLeft)
        XCTAssertFalse(controller.selectPreferredCorner(.bottomLeft))
        XCTAssertEqual(store.saveCount, 0)

        store.shouldThrowOnSave = true
        XCTAssertFalse(controller.selectPreferredCorner(.topRight))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCount, 1)

        store.shouldThrowOnSave = false
        XCTAssertFalse(controller.selectPreferredCorner(.bottomLeft))
        XCTAssertEqual(store.saveCount, 1)
        XCTAssertEqual(controller.lastError, .saveFailed)

        XCTAssertTrue(controller.selectPreferredCorner(.topRight))
        XCTAssertEqual(store.saveCount, 2)
        XCTAssertEqual(controller.snapshot.preferredCorner, .topRight)
        XCTAssertNil(controller.lastError)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardVisualStatesAndAccessibilitySummary() {
        let idle = CornerAnchorCardView(snapshot: CornerAnchorSnapshot())
        XCTAssertEqual(idle.visualState, .idle)
        XCTAssertTrue(idle.accessibilitySummary.contains("no checks yet"))

        let drifting = CornerAnchorCardView(
            snapshot: CornerAnchorSnapshot(preferredCorner: .topLeft, totalChecks: 4, anchoredCount: 2)
        )
        XCTAssertEqual(drifting.visualState, .drifting)
        XCTAssertTrue(drifting.accessibilitySummary.contains("50 percent anchored"))

        let locked = CornerAnchorCardView(
            snapshot: CornerAnchorSnapshot(preferredCorner: .bottomRight, totalChecks: 10, anchoredCount: 8)
        )
        XCTAssertEqual(locked.visualState, .locked)
        XCTAssertTrue(locked.accessibilitySummary.contains("80 percent anchored"))
    }
    #endif
}
