import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileLabelContrastAdvisorTests: XCTestCase {
    func testContrastRatioAndRecommendedForeground() {
        let white = TileColorRGB(red: 1.0, green: 1.0, blue: 1.0)
        let black = TileColorRGB(red: 0.0, green: 0.0, blue: 0.0)
        let ratio = TileLabelContrastAdvisor.contrastRatio(foreground: black, background: white)
        XCTAssertGreaterThan(ratio, 20.9)

        let lowContrastStyle = TileStyle(
            value: 16,
            displayText: "16",
            background: TileColorRGB(red: 0.90, green: 0.90, blue: 0.92),
            foreground: TileColorRGB(red: 0.80, green: 0.80, blue: 0.82),
            fontScale: .regular,
            isEmpty: false
        )
        let boosted = TileLabelContrastAdvisor.resolvedForeground(
            for: lowContrastStyle,
            preference: TileLabelContrastPreference(standard: .aa, autoBoostLowContrast: true)
        )
        XCTAssertGreaterThanOrEqual(
            TileLabelContrastAdvisor.contrastRatio(foreground: boosted, background: lowContrastStyle.background),
            TileContrastStandard.aa.minimumRatio
        )

        let unboosted = TileLabelContrastAdvisor.resolvedForeground(
            for: lowContrastStyle,
            preference: TileLabelContrastPreference(standard: .aa, autoBoostLowContrast: false)
        )
        XCTAssertEqual(unboosted, lowContrastStyle.foreground)
    }

    func testControllerPersistenceAndRecovery() {
        let suiteName = "TileLabelContrastAdvisorTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let key = "test.tile_label_contrast.v1"
        let first = TileLabelContrastController(
            store: UserDefaultsTileLabelContrastStore(userDefaults: defaults, key: key)
        )
        first.selectStandard(.aaa)
        first.toggleAutoBoost()
        XCTAssertEqual(first.preference.standard, .aaa)
        XCTAssertFalse(first.preference.autoBoostLowContrast)

        let second = TileLabelContrastController(
            store: UserDefaultsTileLabelContrastStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(second.preference, first.preference)

        defaults.set(Data("broken".utf8), forKey: key)
        let broken = TileLabelContrastController(
            store: UserDefaultsTileLabelContrastStore(userDefaults: defaults, key: key)
        )
        XCTAssertEqual(broken.lastError, .corruptedData)

        broken.reset()
        XCTAssertNil(broken.lastError)
        XCTAssertEqual(broken.preference, TileLabelContrastPreference())
    }

    func testCorruptedDataGuardsAndSaveFailurePreservesPreference() {
        final class CountingTileLabelContrastStore: TileLabelContrastStore {
            var stored: TileLabelContrastPreference?
            var shouldThrowCorrupted = false
            var shouldThrowOnSave = false
            var saveCalls = 0

            func load() throws -> TileLabelContrastPreference? {
                if shouldThrowCorrupted {
                    throw TileLabelContrastError.corruptedData
                }
                return stored
            }

            func save(_ preference: TileLabelContrastPreference) throws {
                saveCalls += 1
                if shouldThrowOnSave {
                    throw TileLabelContrastError.saveFailed
                }
                stored = preference
            }

            func clear() {
                stored = nil
                shouldThrowCorrupted = false
                shouldThrowOnSave = false
            }
        }

        let corruptedStore = CountingTileLabelContrastStore()
        corruptedStore.shouldThrowCorrupted = true
        let corruptedController = TileLabelContrastController(store: corruptedStore)

        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        corruptedController.selectStandard(.aaa)
        corruptedController.toggleAutoBoost()
        XCTAssertEqual(corruptedController.lastError, .corruptedData)
        XCTAssertEqual(corruptedController.preference, TileLabelContrastPreference())
        XCTAssertEqual(corruptedStore.saveCalls, 0)

        corruptedController.reset()
        XCTAssertNil(corruptedController.lastError)
        corruptedController.selectStandard(.aaa)
        XCTAssertEqual(corruptedStore.saveCalls, 1)
        XCTAssertEqual(corruptedController.preference.standard, .aaa)

        let saveFailStore = CountingTileLabelContrastStore()
        let saveFailController = TileLabelContrastController(store: saveFailStore)
        saveFailController.selectStandard(.aa)
        let expectedPreference = saveFailController.preference

        saveFailStore.shouldThrowOnSave = true
        saveFailController.selectStandard(.aaa)
        XCTAssertEqual(saveFailController.lastError, .saveFailed)
        XCTAssertEqual(saveFailController.preference, expectedPreference)
    }

    func testNoOpSelectStandardSkipsSaveAndPreservesLastError() {
        final class CountingStore: TileLabelContrastStore {
            var stored: TileLabelContrastPreference?
            var shouldThrow = false
            var saveCalls = 0

            func load() throws -> TileLabelContrastPreference? {
                stored
            }

            func save(_ preference: TileLabelContrastPreference) throws {
                saveCalls += 1
                if shouldThrow {
                    throw TileLabelContrastError.saveFailed
                }
                stored = preference
            }

            func clear() {
                stored = nil
                shouldThrow = false
            }
        }

        let store = CountingStore()
        let controller = TileLabelContrastController(store: store)
        let baseline = controller.preference

        store.shouldThrow = true
        controller.selectStandard(.aaa)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.preference, baseline)
        let savesBeforeNoOp = store.saveCalls

        store.shouldThrow = false
        controller.selectStandard(baseline.standard)
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp)

        controller.selectStandard(.aaa)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(store.saveCalls, savesBeforeNoOp + 1)
        XCTAssertEqual(controller.preference.standard, .aaa)
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testBadgeViewText() {
        let badge = TileLabelContrastBadgeView(preference: TileLabelContrastPreference(standard: .aaa, autoBoostLowContrast: true))
        XCTAssertEqual(badge.badgeText, "WCAG AAA (7.0:1) · Boost On")

        let errorBadge = TileLabelContrastBadgeView(preference: TileLabelContrastPreference(), error: .corruptedData)
        XCTAssertEqual(errorBadge.badgeText, "Contrast Error")
    }
    #endif
}
