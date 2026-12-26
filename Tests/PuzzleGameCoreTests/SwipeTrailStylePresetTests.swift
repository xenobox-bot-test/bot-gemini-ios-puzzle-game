import Foundation
import XCTest
@testable import PuzzleGameCore

final class SwipeTrailStylePresetTests: XCTestCase {
    func testSnapshotTrailWidthAndStatusLabels() {
        let defaultSnapshot = SwipeTrailStylePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.style, .subtle)
        XCTAssertTrue(defaultSnapshot.scaleWithVelocity)
        XCTAssertTrue(defaultSnapshot.fadeOnRelease)
        XCTAssertEqual(defaultSnapshot.effectiveTrailWidthPoints(forVelocityPointsPerSecond: 600.0), 3.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveTrailWidthPoints(forVelocityPointsPerSecond: 100.0), 1.5, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveTrailWidthPoints(forVelocityPointsPerSecond: 2000.0), 5.4, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveTrailWidthPoints(forVelocityPointsPerSecond: -50.0), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveTrailWidthPoints(forVelocityPointsPerSecond: .nan), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveTrailWidthPoints(forVelocityPointsPerSecond: .infinity), 0.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (velocity, fade)")

        let off = SwipeTrailStylePresetSnapshot(style: .off, scaleWithVelocity: true, fadeOnRelease: true)
        XCTAssertFalse(off.isVisible)
        XCTAssertEqual(off.effectiveTrailWidthPoints(forVelocityPointsPerSecond: 600.0), 0.0)
        XCTAssertEqual(off.statusLabel, "Off")

        let fixedRibbon = SwipeTrailStylePresetSnapshot(style: .ribbon, scaleWithVelocity: false, fadeOnRelease: false)
        XCTAssertEqual(fixedRibbon.effectiveTrailWidthPoints(forVelocityPointsPerSecond: 1200.0), 8.0, accuracy: 0.001)
        XCTAssertEqual(fixedRibbon.statusLabel, "Ribbon")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = SwipeTrailStylePresetController()
        XCTAssertFalse(controller.selectStyle(.subtle))
        XCTAssertFalse(controller.setScaleWithVelocity(true))
        XCTAssertFalse(controller.setFadeOnRelease(true))

        XCTAssertTrue(controller.selectStyle(.spark))
        XCTAssertTrue(controller.setFadeOnRelease(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Spark (velocity)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setScaleWithVelocity(false))
        XCTAssertFalse(controller.setFadeOnRelease(true))
        XCTAssertTrue(controller.snapshot.scaleWithVelocity)
        XCTAssertFalse(controller.snapshot.fadeOnRelease)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "SwipeTrailStylePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.swipe_trail_style_preset.v1"

        let store = UserDefaultsSwipeTrailStylePresetStore(userDefaults: defaults, key: key)
        let controller = SwipeTrailStylePresetController(store: store)
        XCTAssertTrue(controller.selectStyle(.ribbon))
        XCTAssertTrue(controller.setScaleWithVelocity(false))

        let reloaded = SwipeTrailStylePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.style, .ribbon)
        XCTAssertFalse(reloaded.snapshot.scaleWithVelocity)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = SwipeTrailStylePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setScaleWithVelocity(true))
        XCTAssertFalse(corrupted.setFadeOnRelease(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, SwipeTrailStylePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveSwipeTrailStylePresetStore: SwipeTrailStylePresetStore {
            private(set) var clearCount = 0
            private let snapshot = SwipeTrailStylePresetSnapshot()

            func load() throws -> SwipeTrailStylePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: SwipeTrailStylePresetSnapshot) throws {
                throw SwipeTrailStylePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveSwipeTrailStylePresetStore()
        let controller = SwipeTrailStylePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectStyle(.spark))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, SwipeTrailStylePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let offCard = SwipeTrailStylePresetCardView(
            snapshot: SwipeTrailStylePresetSnapshot(style: .off)
        )
        XCTAssertEqual(offCard.visualState, .hidden)
        XCTAssertEqual(offCard.velocityButtonLabel, "Velocity: Disabled")
        XCTAssertEqual(offCard.fadeButtonLabel, "Fade: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Swipe trail style: Off")
        _ = offCard.body

        let sleekCard = SwipeTrailStylePresetCardView(
            snapshot: SwipeTrailStylePresetSnapshot(style: .subtle)
        )
        XCTAssertEqual(sleekCard.visualState, .sleek)
        XCTAssertEqual(sleekCard.velocityButtonLabel, "Velocity: On")
        XCTAssertEqual(sleekCard.fadeButtonLabel, "Fade: On")
        _ = sleekCard.body

        var selectedStyle: SwipeTrailStyleOption?
        var toggledVelocity = false
        var toggledFade = false
        let sparkCard = SwipeTrailStylePresetCardView(
            snapshot: SwipeTrailStylePresetSnapshot(style: .spark, scaleWithVelocity: true, fadeOnRelease: true),
            onSelectStyle: { selectedStyle = $0 },
            onToggleScaleWithVelocity: { toggledVelocity = true },
            onToggleFadeOnRelease: { toggledFade = true }
        )
        XCTAssertEqual(sparkCard.visualState, .expressive)
        XCTAssertEqual(sparkCard.velocityButtonLabel, "Velocity: On")
        XCTAssertEqual(sparkCard.fadeButtonLabel, "Fade: On")
        XCTAssertTrue(sparkCard.accessibilitySummary.contains("Velocity width scaling enabled"))
        XCTAssertTrue(sparkCard.accessibilitySummary.contains("Fade on release enabled"))
        sparkCard.onSelectStyle?(.ribbon)
        sparkCard.onToggleScaleWithVelocity?()
        sparkCard.onToggleFadeOnRelease?()
        XCTAssertEqual(selectedStyle, .ribbon)
        XCTAssertTrue(toggledVelocity)
        XCTAssertTrue(toggledFade)
        _ = sparkCard.body

        var didReset = false
        let errorBanner = SwipeTrailStylePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
