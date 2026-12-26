import Foundation
import XCTest
@testable import PuzzleGameCore

final class GestureDeadzonePresetTests: XCTestCase {
    func testSnapshotSwipeRulesAndFallbacks() {
        let defaultSnapshot = GestureDeadzonePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.minimumDistancePoints, 20)
        XCTAssertTrue(defaultSnapshot.requireDirectionalLock)
        XCTAssertFalse(defaultSnapshot.ignoreEdgeSwipes)
        XCTAssertEqual(defaultSnapshot.statusLabel, "20pt (lock)")

        XCTAssertFalse(defaultSnapshot.shouldAcceptSwipe(deltaX: 19, deltaY: 0))
        XCTAssertTrue(defaultSnapshot.shouldAcceptSwipe(deltaX: 20, deltaY: 0))
        XCTAssertFalse(defaultSnapshot.shouldAcceptSwipe(deltaX: 25, deltaY: 22))
        XCTAssertTrue(defaultSnapshot.shouldAcceptSwipe(deltaX: 30, deltaY: 10))

        let fallbackSnapshot = GestureDeadzonePresetSnapshot(minimumDistancePoints: 99)
        XCTAssertEqual(fallbackSnapshot.minimumDistancePoints, GestureDeadzonePresetSnapshot.defaultDistancePoints)

        let edgeSafe = GestureDeadzonePresetSnapshot(minimumDistancePoints: 12, requireDirectionalLock: false, ignoreEdgeSwipes: true)
        XCTAssertFalse(edgeSafe.shouldAcceptSwipe(deltaX: 40, deltaY: 0, startedNearEdge: true))
        XCTAssertTrue(edgeSafe.shouldAcceptSwipe(deltaX: 12, deltaY: 12, startedNearEdge: false))
        XCTAssertFalse(edgeSafe.shouldAcceptSwipe(deltaX: .nan, deltaY: 30, startedNearEdge: false))
        XCTAssertFalse(edgeSafe.shouldAcceptSwipe(deltaX: 30, deltaY: .nan, startedNearEdge: false))
        XCTAssertFalse(edgeSafe.shouldAcceptSwipe(deltaX: .infinity, deltaY: 0, startedNearEdge: false))
        XCTAssertFalse(defaultSnapshot.shouldAcceptSwipe(deltaX: -.infinity, deltaY: 0))
        XCTAssertEqual(edgeSafe.statusLabel, "12pt (no edge)")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = GestureDeadzonePresetController()
        XCTAssertFalse(controller.selectMinimumDistancePoints(20))
        XCTAssertFalse(controller.selectMinimumDistancePoints(17))
        XCTAssertFalse(controller.setRequireDirectionalLock(true))
        XCTAssertFalse(controller.setIgnoreEdgeSwipes(false))

        XCTAssertTrue(controller.selectMinimumDistancePoints(48))
        XCTAssertTrue(controller.setIgnoreEdgeSwipes(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "48pt (lock, no edge)")
        XCTAssertFalse(controller.shouldAcceptSwipe(deltaX: 40, deltaY: 0))
        XCTAssertTrue(controller.shouldAcceptSwipe(deltaX: 50, deltaY: 0))
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "GestureDeadzonePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.gesture_deadzone_preset.v1"

        let store = UserDefaultsGestureDeadzonePresetStore(userDefaults: defaults, key: key)
        let controller = GestureDeadzonePresetController(store: store)
        XCTAssertTrue(controller.selectMinimumDistancePoints(32))
        XCTAssertTrue(controller.setIgnoreEdgeSwipes(true))

        let reloaded = GestureDeadzonePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.minimumDistancePoints, 32)
        XCTAssertTrue(reloaded.snapshot.ignoreEdgeSwipes)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"minimumDistancePoints":25,"requireDirectionalLock":true,"ignoreEdgeSwipes":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = GestureDeadzonePresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectMinimumDistancePoints(48))
            XCTAssertFalse(corrupted.setRequireDirectionalLock(false))
            XCTAssertFalse(corrupted.setIgnoreEdgeSwipes(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, GestureDeadzonePresetSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let responsiveCard = GestureDeadzonePresetCardView(
            snapshot: GestureDeadzonePresetSnapshot(minimumDistancePoints: 12)
        )
        XCTAssertEqual(responsiveCard.visualState, .responsive)
        _ = responsiveCard.body

        let balancedCard = GestureDeadzonePresetCardView(
            snapshot: GestureDeadzonePresetSnapshot(minimumDistancePoints: 20)
        )
        XCTAssertEqual(balancedCard.visualState, .balanced)
        _ = balancedCard.body

        var selectedDistance: Int?
        var toggledLock = false
        var toggledEdge = false
        let strictCard = GestureDeadzonePresetCardView(
            snapshot: GestureDeadzonePresetSnapshot(minimumDistancePoints: 48, requireDirectionalLock: true, ignoreEdgeSwipes: true),
            onSelectDistance: { selectedDistance = $0 },
            onToggleDirectionalLock: { toggledLock = true },
            onToggleIgnoreEdgeSwipes: { toggledEdge = true }
        )
        XCTAssertEqual(strictCard.visualState, .strict)
        XCTAssertTrue(strictCard.accessibilitySummary.contains("Directional lock enabled"))
        XCTAssertTrue(strictCard.accessibilitySummary.contains("Edge swipes ignored"))
        strictCard.onSelectDistance?(32)
        strictCard.onToggleDirectionalLock?()
        strictCard.onToggleIgnoreEdgeSwipes?()
        XCTAssertEqual(selectedDistance, 32)
        XCTAssertTrue(toggledLock)
        XCTAssertTrue(toggledEdge)
        _ = strictCard.body

        var didReset = false
        let errorBanner = GestureDeadzonePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveGestureDeadzonePresetStore: GestureDeadzonePresetStore {
            private(set) var clearCount = 0
            private let snapshot = GestureDeadzonePresetSnapshot()

            func load() throws -> GestureDeadzonePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: GestureDeadzonePresetSnapshot) throws {
                throw GestureDeadzonePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveGestureDeadzonePresetStore()
        let controller = GestureDeadzonePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectMinimumDistancePoints(32))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, GestureDeadzonePresetSnapshot())
    }
}
