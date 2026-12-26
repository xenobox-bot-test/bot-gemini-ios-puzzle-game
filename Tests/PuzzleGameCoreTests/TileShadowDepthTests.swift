import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileShadowDepthTests: XCTestCase {
    func testLevelsSnapshotAndEffectiveRadius() {
        XCTAssertEqual(TileShadowLevel.flat.radiusPoints, 0.0)
        XCTAssertLessThan(TileShadowLevel.flat.radiusPoints, TileShadowLevel.subtle.radiusPoints)
        XCTAssertLessThan(TileShadowLevel.subtle.radiusPoints, TileShadowLevel.medium.radiusPoints)
        XCTAssertLessThan(TileShadowLevel.medium.radiusPoints, TileShadowLevel.deep.radiusPoints)

        let defaultSnapshot = TileShadowDepthSnapshot()
        XCTAssertTrue(defaultSnapshot.hasShadow)
        XCTAssertEqual(defaultSnapshot.level, .subtle)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle (boost)")
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(forTileValue: 64), 2.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveRadiusPoints(forTileValue: 512), 3.0, accuracy: 0.001)

        let darkSnapshot = TileShadowDepthSnapshot(level: .deep, boostHighValueTiles: false, softenInDarkMode: true)
        XCTAssertEqual(darkSnapshot.effectiveRadiusPoints(forTileValue: 1024, isDarkMode: true), 6.0, accuracy: 0.001)
        XCTAssertEqual(darkSnapshot.statusLabel, "Deep (dark-soft)")

        let flatSnapshot = TileShadowDepthSnapshot(level: .flat, boostHighValueTiles: true, softenInDarkMode: true)
        XCTAssertEqual(flatSnapshot.effectiveRadiusPoints(forTileValue: 2048, isDarkMode: true), 0.0)
        XCTAssertEqual(flatSnapshot.statusLabel, "Flat")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = TileShadowDepthController()
        XCTAssertFalse(controller.selectLevel(.subtle))
        XCTAssertFalse(controller.setBoostHighValueTiles(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(false))

        XCTAssertTrue(controller.selectLevel(.medium))
        XCTAssertTrue(controller.setSoftenInDarkMode(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (boost, dark-soft)")

        XCTAssertTrue(controller.setBoostHighValueTiles(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Medium (dark-soft)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileShadowDepthTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_shadow_depth.v1"

        let store = UserDefaultsTileShadowDepthStore(userDefaults: defaults, key: key)
        let controller = TileShadowDepthController(store: store)
        XCTAssertTrue(controller.selectLevel(.deep))
        XCTAssertTrue(controller.setSoftenInDarkMode(true))

        let reloaded = TileShadowDepthController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.level, .deep)
        XCTAssertTrue(reloaded.snapshot.softenInDarkMode)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"level":"heavy","boostHighValueTiles":true,"softenInDarkMode":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = TileShadowDepthController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectLevel(.flat))
            XCTAssertFalse(corrupted.setBoostHighValueTiles(false))
            XCTAssertFalse(corrupted.setSoftenInDarkMode(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, TileShadowDepthSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let flatCard = TileShadowDepthCardView(
            snapshot: TileShadowDepthSnapshot(level: .flat)
        )
        XCTAssertEqual(flatCard.visualState, .flat)
        XCTAssertEqual(flatCard.accessibilitySummary, "Tile shadow depth: Flat")
        _ = flatCard.body

        let elevatedCard = TileShadowDepthCardView(
            snapshot: TileShadowDepthSnapshot(level: .medium)
        )
        XCTAssertEqual(elevatedCard.visualState, .elevated)
        _ = elevatedCard.body

        var selectedLevel: TileShadowLevel?
        var toggledBoost = false
        var toggledDark = false
        let dramaticCard = TileShadowDepthCardView(
            snapshot: TileShadowDepthSnapshot(level: .deep, boostHighValueTiles: true, softenInDarkMode: true),
            onSelectLevel: { selectedLevel = $0 },
            onToggleBoostHighValueTiles: { toggledBoost = true },
            onToggleSoftenInDarkMode: { toggledDark = true }
        )
        XCTAssertEqual(dramaticCard.visualState, .dramatic)
        XCTAssertTrue(dramaticCard.accessibilitySummary.contains("High-value tile shadow boost enabled"))
        XCTAssertTrue(dramaticCard.accessibilitySummary.contains("Dark mode shadow softening enabled"))
        dramaticCard.onSelectLevel?(.subtle)
        dramaticCard.onToggleBoostHighValueTiles?()
        dramaticCard.onToggleSoftenInDarkMode?()
        XCTAssertEqual(selectedLevel, .subtle)
        XCTAssertTrue(toggledBoost)
        XCTAssertTrue(toggledDark)
        _ = dramaticCard.body

        var didReset = false
        let errorBanner = TileShadowDepthErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileShadowDepthStore: TileShadowDepthStore {
            private(set) var clearCount = 0
            private let snapshot = TileShadowDepthSnapshot()

            func load() throws -> TileShadowDepthSnapshot {
                snapshot
            }

            func save(_ snapshot: TileShadowDepthSnapshot) throws {
                throw TileShadowDepthError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileShadowDepthStore()
        let controller = TileShadowDepthController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectLevel(.deep))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileShadowDepthSnapshot())
    }
}
