import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileFontWeightPresetTests: XCTestCase {
    func testSnapshotFontSizingAndStatusLabels() {
        let defaultSnapshot = TileFontWeightPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.weight, .bold)
        XCTAssertTrue(defaultSnapshot.autoShrinkLargeValues)
        XCTAssertTrue(defaultSnapshot.tabularDigits)
        XCTAssertEqual(defaultSnapshot.effectiveFontSizePoints(forDigitCount: 2, basePoints: 28.0), 28.0, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveFontSizePoints(forDigitCount: 3, basePoints: 28.0), 24.64, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveFontSizePoints(forDigitCount: 4, basePoints: 28.0), 21.28, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveFontSizePoints(forDigitCount: 6, basePoints: 28.0), 17.92, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveFontSizePoints(forDigitCount: 4, basePoints: 0.0), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveFontSizePoints(forDigitCount: 4, basePoints: -10.0), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveFontSizePoints(forDigitCount: 4, basePoints: .nan), 0.0)
        XCTAssertEqual(defaultSnapshot.effectiveFontSizePoints(forDigitCount: 4, basePoints: .infinity), 0.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Bold (auto-fit, tabular)")

        let plain = TileFontWeightPresetSnapshot(weight: .regular, autoShrinkLargeValues: false, tabularDigits: false)
        XCTAssertEqual(plain.effectiveFontSizePoints(forDigitCount: 5, basePoints: 28.0), 28.0, accuracy: 0.001)
        XCTAssertEqual(plain.statusLabel, "Regular")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileFontWeightPresetController()
        XCTAssertFalse(controller.selectWeight(.bold))
        XCTAssertFalse(controller.setAutoShrinkLargeValues(true))
        XCTAssertFalse(controller.setTabularDigits(true))

        XCTAssertTrue(controller.selectWeight(.black))
        XCTAssertTrue(controller.setTabularDigits(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Black (auto-fit)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileFontWeightPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_font_weight_preset.v1"

        let store = UserDefaultsTileFontWeightPresetStore(userDefaults: defaults, key: key)
        let controller = TileFontWeightPresetController(store: store)
        XCTAssertTrue(controller.selectWeight(.light))
        XCTAssertTrue(controller.setAutoShrinkLargeValues(false))

        let reloaded = TileFontWeightPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.weight, .light)
        XCTAssertFalse(reloaded.snapshot.autoShrinkLargeValues)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileFontWeightPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectWeight(.black))
        XCTAssertFalse(corrupted.setAutoShrinkLargeValues(true))
        XCTAssertFalse(corrupted.setTabularDigits(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileFontWeightPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileFontWeightPresetStore: TileFontWeightPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileFontWeightPresetSnapshot()

            func load() throws -> TileFontWeightPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileFontWeightPresetSnapshot) throws {
                throw TileFontWeightPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileFontWeightPresetStore()
        let controller = TileFontWeightPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectWeight(.light))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileFontWeightPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let lightCard = TileFontWeightPresetCardView(
            snapshot: TileFontWeightPresetSnapshot(weight: .light, autoShrinkLargeValues: false, tabularDigits: false)
        )
        XCTAssertEqual(lightCard.visualState, .delicate)
        XCTAssertEqual(lightCard.accessibilitySummary, "Tile font weight: Light")
        _ = lightCard.body

        let balancedCard = TileFontWeightPresetCardView(
            snapshot: TileFontWeightPresetSnapshot(weight: .regular)
        )
        XCTAssertEqual(balancedCard.visualState, .balanced)
        _ = balancedCard.body

        var selectedWeight: TileFontWeightOption?
        var toggledAutoFit = false
        var toggledTabular = false
        let heavyCard = TileFontWeightPresetCardView(
            snapshot: TileFontWeightPresetSnapshot(weight: .black, autoShrinkLargeValues: true, tabularDigits: true),
            onSelectWeight: { selectedWeight = $0 },
            onToggleAutoShrinkLargeValues: { toggledAutoFit = true },
            onToggleTabularDigits: { toggledTabular = true }
        )
        XCTAssertEqual(heavyCard.visualState, .heavy)
        XCTAssertTrue(heavyCard.accessibilitySummary.contains("Auto-fit for large values enabled"))
        XCTAssertTrue(heavyCard.accessibilitySummary.contains("Tabular digits enabled"))
        heavyCard.onSelectWeight?(.bold)
        heavyCard.onToggleAutoShrinkLargeValues?()
        heavyCard.onToggleTabularDigits?()
        XCTAssertEqual(selectedWeight, .bold)
        XCTAssertTrue(toggledAutoFit)
        XCTAssertTrue(toggledTabular)
        _ = heavyCard.body

        var didReset = false
        let errorBanner = TileFontWeightPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
