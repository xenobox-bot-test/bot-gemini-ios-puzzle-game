import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardRotationHintTests: XCTestCase {
    func testSnapshotSanitizationAndControllerTransitions() {
        let disabled = BoardRotationHintSnapshot(isEnabled: false, totalHintsShown: -3, isHintVisible: true)
        XCTAssertEqual(disabled.totalHintsShown, 0)
        XCTAssertFalse(disabled.isHintVisible)

        let controller = BoardRotationHintController()
        XCTAssertTrue(controller.snapshot.isEnabled)
        XCTAssertFalse(controller.snapshot.isHintVisible)
        XCTAssertFalse(controller.dismissHint())
        XCTAssertFalse(controller.selectDirection(.clockwise))

        XCTAssertTrue(controller.showHint(direction: .counterClockwise))
        XCTAssertTrue(controller.snapshot.isHintVisible)
        XCTAssertEqual(controller.snapshot.preferredDirection, .counterClockwise)
        XCTAssertEqual(controller.snapshot.totalHintsShown, 1)

        XCTAssertTrue(controller.dismissHint())
        XCTAssertFalse(controller.snapshot.isHintVisible)
        XCTAssertEqual(controller.snapshot.totalHintsShown, 1)

        XCTAssertTrue(controller.setEnabled(false))
        XCTAssertFalse(controller.setEnabled(false))
        XCTAssertFalse(controller.showHint())
        XCTAssertFalse(controller.selectDirection(.clockwise))
        XCTAssertEqual(controller.snapshot.preferredDirection, .counterClockwise)
        XCTAssertEqual(controller.snapshot.totalHintsShown, 1)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() throws {
        let suiteName = "BoardRotationHintTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_rotation_hint.v1"

        let store = UserDefaultsBoardRotationHintStore(userDefaults: defaults, key: key)
        let controller = BoardRotationHintController(store: store)
        XCTAssertTrue(controller.showHint(direction: .counterClockwise))

        let reloaded = BoardRotationHintController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.preferredDirection, .counterClockwise)
        XCTAssertEqual(reloaded.snapshot.totalHintsShown, 1)
        XCTAssertTrue(reloaded.snapshot.isHintVisible)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"isEnabled":true,"preferredDirection":"diagonal","totalHintsShown":0,"isHintVisible":false}"#.utf8),
            Data(#"{"isEnabled":true,"preferredDirection":"clockwise","totalHintsShown":-1,"isHintVisible":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = BoardRotationHintController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.setEnabled(false))
            XCTAssertFalse(corrupted.showHint())
            XCTAssertFalse(corrupted.dismissHint())
            XCTAssertFalse(corrupted.selectDirection(.counterClockwise))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, BoardRotationHintSnapshot())
        }
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardRotationHintStore: BoardRotationHintStore {
            private(set) var clearCount = 0
            var errorToThrow: Error = BoardRotationHintError.saveFailed
            private let snapshot = BoardRotationHintSnapshot()

            func load() throws -> BoardRotationHintSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardRotationHintSnapshot) throws {
                throw errorToThrow
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardRotationHintStore()
        let controller = BoardRotationHintController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.setEnabled(false))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        store.errorToThrow = NSError(domain: "BoardRotationHintTests", code: 1)
        XCTAssertFalse(controller.showHint(direction: .counterClockwise))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        XCTAssertFalse(controller.selectDirection(.counterClockwise))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardRotationHintSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesAndErrorBanner() {
        let disabledCard = BoardRotationHintCardView(
            snapshot: BoardRotationHintSnapshot(isEnabled: false),
            onToggleEnabled: {}
        )
        XCTAssertEqual(disabledCard.visualState, .disabled)
        _ = disabledCard.body

        let idleCard = BoardRotationHintCardView(
            snapshot: BoardRotationHintSnapshot(isEnabled: true, preferredDirection: .clockwise),
            onToggleEnabled: {},
            onSelectDirection: { _ in }
        )
        XCTAssertEqual(idleCard.visualState, .idle)
        _ = idleCard.body

        let showingCard = BoardRotationHintCardView(
            snapshot: BoardRotationHintSnapshot(isEnabled: true, preferredDirection: .counterClockwise, totalHintsShown: 2, isHintVisible: true),
            onDismiss: {},
            onSelectDirection: { _ in }
        )
        XCTAssertEqual(showingCard.visualState, .showing)
        XCTAssertTrue(showingCard.accessibilitySummary.contains("counter-clockwise"))
        XCTAssertTrue(showingCard.accessibilitySummary.contains("Shown 2 times."))
        let singularCard = BoardRotationHintCardView(
            snapshot: BoardRotationHintSnapshot(isEnabled: true, preferredDirection: .clockwise, totalHintsShown: 1, isHintVisible: true)
        )
        XCTAssertTrue(singularCard.accessibilitySummary.contains("Shown 1 time."))
        _ = showingCard.body

        let errorBanner = BoardRotationHintErrorBannerView(error: .corruptedData, onReset: {})
        _ = errorBanner.body
    }
    #endif
}
