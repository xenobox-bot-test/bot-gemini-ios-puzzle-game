import Foundation
import XCTest
@testable import PuzzleGameCore

final class GridLineOpacityPresetTests: XCTestCase {
    func testLevelsSnapshotAndEffectiveValues() {
        XCTAssertEqual(GridLineOpacityLevel.hidden.opacityValue, 0.0)
        XCTAssertLessThan(GridLineOpacityLevel.hidden.opacityValue, GridLineOpacityLevel.subtle.opacityValue)
        XCTAssertLessThan(GridLineOpacityLevel.subtle.opacityValue, GridLineOpacityLevel.balanced.opacityValue)
        XCTAssertLessThan(GridLineOpacityLevel.balanced.opacityValue, GridLineOpacityLevel.prominent.opacityValue)

        let defaultSnapshot = GridLineOpacityPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.level, .balanced)
        XCTAssertFalse(defaultSnapshot.showCornerGuideDots)
        XCTAssertFalse(defaultSnapshot.thickerOuterBorder)
        XCTAssertEqual(defaultSnapshot.effectiveLineOpacity, 0.45)
        XCTAssertEqual(defaultSnapshot.outerBorderWidthPoints, 1.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Balanced")

        let accentedSnapshot = GridLineOpacityPresetSnapshot(
            level: .prominent,
            showCornerGuideDots: true,
            thickerOuterBorder: true
        )
        XCTAssertEqual(accentedSnapshot.effectiveLineOpacity, 0.80)
        XCTAssertEqual(accentedSnapshot.outerBorderWidthPoints, 2.5)
        XCTAssertEqual(accentedSnapshot.statusLabel, "Prominent (dots, thick border)")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = GridLineOpacityPresetController()
        XCTAssertFalse(controller.selectLevel(.balanced))
        XCTAssertFalse(controller.setShowCornerGuideDots(false))
        XCTAssertFalse(controller.setThickerOuterBorder(false))

        XCTAssertTrue(controller.selectLevel(.hidden))
        XCTAssertFalse(controller.snapshot.isVisible)
        XCTAssertEqual(controller.snapshot.effectiveLineOpacity, 0.0)
        XCTAssertEqual(controller.snapshot.outerBorderWidthPoints, 1.0)
        XCTAssertEqual(controller.snapshot.statusLabel, "Hidden")

        XCTAssertFalse(controller.setShowCornerGuideDots(true))
        XCTAssertFalse(controller.setThickerOuterBorder(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Hidden")
        XCTAssertEqual(controller.snapshot.outerBorderWidthPoints, 1.0)

        XCTAssertTrue(controller.selectLevel(.subtle))
        XCTAssertTrue(controller.snapshot.isVisible)
        XCTAssertTrue(controller.setShowCornerGuideDots(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Subtle (dots)")

        XCTAssertTrue(controller.setThickerOuterBorder(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Subtle (dots, thick border)")
        XCTAssertEqual(controller.snapshot.outerBorderWidthPoints, 2.5)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "GridLineOpacityPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.grid_line_opacity_preset.v1"

        let store = UserDefaultsGridLineOpacityPresetStore(userDefaults: defaults, key: key)
        let controller = GridLineOpacityPresetController(store: store)
        XCTAssertTrue(controller.selectLevel(.subtle))
        XCTAssertTrue(controller.setThickerOuterBorder(true))

        let reloaded = GridLineOpacityPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.level, .subtle)
        XCTAssertTrue(reloaded.snapshot.thickerOuterBorder)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"level":"neon","showCornerGuideDots":true,"thickerOuterBorder":false}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = GridLineOpacityPresetController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectLevel(.prominent))
            XCTAssertFalse(corrupted.setShowCornerGuideDots(true))
            XCTAssertFalse(corrupted.setThickerOuterBorder(true))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, GridLineOpacityPresetSnapshot())
        }
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveGridLineOpacityPresetStore: GridLineOpacityPresetStore {
            private(set) var clearCount = 0
            var errorToThrow: Error = GridLineOpacityPresetError.saveFailed
            private let snapshot = GridLineOpacityPresetSnapshot()

            func load() throws -> GridLineOpacityPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: GridLineOpacityPresetSnapshot) throws {
                throw errorToThrow
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveGridLineOpacityPresetStore()
        let controller = GridLineOpacityPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectLevel(.prominent))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        store.errorToThrow = NSError(domain: "GridLineOpacityPresetTests", code: 1)
        XCTAssertFalse(controller.setShowCornerGuideDots(true))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        XCTAssertFalse(controller.setThickerOuterBorder(true))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, GridLineOpacityPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let hiddenCard = GridLineOpacityPresetCardView(
            snapshot: GridLineOpacityPresetSnapshot(
                level: .hidden,
                showCornerGuideDots: true,
                thickerOuterBorder: true
            )
        )
        XCTAssertEqual(hiddenCard.visualState, .hidden)
        XCTAssertEqual(hiddenCard.cornerGuideDotsButtonLabel, "Guide Dots: Disabled")
        XCTAssertEqual(hiddenCard.thickerOuterBorderButtonLabel, "Outer Border: Disabled")
        XCTAssertEqual(hiddenCard.accessibilitySummary, "Grid line opacity: Hidden")
        XCTAssertEqual(hiddenCard.snapshot.outerBorderWidthPoints, 1.0)
        _ = hiddenCard.body

        let visibleCard = GridLineOpacityPresetCardView(
            snapshot: GridLineOpacityPresetSnapshot(level: .balanced)
        )
        XCTAssertEqual(visibleCard.visualState, .visible)
        _ = visibleCard.body

        var selectedLevel: GridLineOpacityLevel?
        var toggledDots = false
        var toggledBorder = false
        let accentedCard = GridLineOpacityPresetCardView(
            snapshot: GridLineOpacityPresetSnapshot(level: .subtle, showCornerGuideDots: true, thickerOuterBorder: true),
            onSelectLevel: { selectedLevel = $0 },
            onToggleCornerGuideDots: { toggledDots = true },
            onToggleThickerOuterBorder: { toggledBorder = true }
        )
        XCTAssertEqual(accentedCard.visualState, .accented)
        XCTAssertTrue(accentedCard.accessibilitySummary.contains("Corner guide dots enabled"))
        XCTAssertTrue(accentedCard.accessibilitySummary.contains("Thicker outer border enabled"))
        accentedCard.onSelectLevel?(.prominent)
        accentedCard.onToggleCornerGuideDots?()
        accentedCard.onToggleThickerOuterBorder?()
        XCTAssertEqual(selectedLevel, .prominent)
        XCTAssertTrue(toggledDots)
        XCTAssertTrue(toggledBorder)
        _ = accentedCard.body

        var didReset = false
        let errorBanner = GridLineOpacityPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
