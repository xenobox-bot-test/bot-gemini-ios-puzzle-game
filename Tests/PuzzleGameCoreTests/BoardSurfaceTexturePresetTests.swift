import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardSurfaceTexturePresetTests: XCTestCase {
    func testSnapshotIntensityGuardsAndStatusLabels() {
        let defaultSnapshot = BoardSurfaceTexturePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.texture, .matte)
        XCTAssertTrue(defaultSnapshot.reduceInLowPowerMode)
        XCTAssertTrue(defaultSnapshot.subtleInDarkMode)
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.effectiveIntensity(), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveIntensity(isDarkMode: true), 0.06, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveIntensity(lowPowerModeEnabled: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Matte (power-safe, dark-soft)")

        let none = BoardSurfaceTexturePresetSnapshot(
            texture: .none,
            reduceInLowPowerMode: true,
            subtleInDarkMode: true
        )
        XCTAssertFalse(none.isEnabled)
        XCTAssertEqual(none.effectiveIntensity(), 0.0, accuracy: 0.0001)
        XCTAssertEqual(none.statusLabel, "None")

        let slatePlain = BoardSurfaceTexturePresetSnapshot(
            texture: .slate,
            reduceInLowPowerMode: false,
            subtleInDarkMode: false
        )
        XCTAssertEqual(slatePlain.effectiveIntensity(isDarkMode: true, lowPowerModeEnabled: true), 0.30, accuracy: 0.0001)
        XCTAssertEqual(slatePlain.statusLabel, "Slate")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardSurfaceTexturePresetController()
        XCTAssertFalse(controller.selectTexture(.matte))
        XCTAssertFalse(controller.setReduceInLowPowerMode(true))
        XCTAssertFalse(controller.setSubtleInDarkMode(true))

        XCTAssertTrue(controller.selectTexture(.grain))
        XCTAssertTrue(controller.setSubtleInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Grain (power-safe)")

        XCTAssertTrue(controller.selectTexture(.none))
        XCTAssertFalse(controller.setReduceInLowPowerMode(false))
        XCTAssertFalse(controller.setSubtleInDarkMode(true))
        XCTAssertTrue(controller.snapshot.reduceInLowPowerMode)
        XCTAssertFalse(controller.snapshot.subtleInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardSurfaceTexturePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_surface_texture_preset.v1"

        let store = UserDefaultsBoardSurfaceTexturePresetStore(userDefaults: defaults, key: key)
        let controller = BoardSurfaceTexturePresetController(store: store)
        XCTAssertTrue(controller.selectTexture(.slate))
        XCTAssertTrue(controller.setReduceInLowPowerMode(false))

        let reloaded = BoardSurfaceTexturePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.texture, .slate)
        XCTAssertFalse(reloaded.snapshot.reduceInLowPowerMode)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardSurfaceTexturePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectTexture(.none))
        XCTAssertFalse(corrupted.setReduceInLowPowerMode(true))
        XCTAssertFalse(corrupted.setSubtleInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardSurfaceTexturePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardSurfaceTexturePresetStore: BoardSurfaceTexturePresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardSurfaceTexturePresetSnapshot()

            func load() throws -> BoardSurfaceTexturePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardSurfaceTexturePresetSnapshot) throws {
                throw BoardSurfaceTexturePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardSurfaceTexturePresetStore()
        let controller = BoardSurfaceTexturePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectTexture(.grain))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardSurfaceTexturePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let noneCard = BoardSurfaceTexturePresetCardView(
            snapshot: BoardSurfaceTexturePresetSnapshot(texture: .none, reduceInLowPowerMode: true, subtleInDarkMode: true)
        )
        XCTAssertEqual(noneCard.visualState, .smooth)
        XCTAssertEqual(noneCard.powerSafeButtonLabel, "Power-Safe: Disabled")
        XCTAssertEqual(noneCard.darkSoftButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(noneCard.accessibilitySummary, "Board surface texture: None")
        _ = noneCard.body

        let matteCard = BoardSurfaceTexturePresetCardView(
            snapshot: BoardSurfaceTexturePresetSnapshot(texture: .matte, reduceInLowPowerMode: true, subtleInDarkMode: false)
        )
        XCTAssertEqual(matteCard.visualState, .tactile)
        XCTAssertEqual(matteCard.powerSafeButtonLabel, "Power-Safe: On")
        XCTAssertEqual(matteCard.darkSoftButtonLabel, "Dark Soft: Off")
        _ = matteCard.body

        var selectedTexture: BoardSurfaceTextureOption?
        var toggledPower = false
        var toggledDark = false
        let slateCard = BoardSurfaceTexturePresetCardView(
            snapshot: BoardSurfaceTexturePresetSnapshot(texture: .slate, reduceInLowPowerMode: true, subtleInDarkMode: true),
            onSelectTexture: { selectedTexture = $0 },
            onToggleReduceInLowPowerMode: { toggledPower = true },
            onToggleSubtleInDarkMode: { toggledDark = true }
        )
        XCTAssertEqual(slateCard.visualState, .rich)
        XCTAssertEqual(slateCard.powerSafeButtonLabel, "Power-Safe: On")
        XCTAssertEqual(slateCard.darkSoftButtonLabel, "Dark Soft: On")
        XCTAssertTrue(slateCard.accessibilitySummary.contains("Reduced in Low Power Mode"))
        XCTAssertTrue(slateCard.accessibilitySummary.contains("Softened in dark mode"))
        slateCard.onSelectTexture?(.grain)
        slateCard.onToggleReduceInLowPowerMode?()
        slateCard.onToggleSubtleInDarkMode?()
        XCTAssertEqual(selectedTexture, .grain)
        XCTAssertTrue(toggledPower)
        XCTAssertTrue(toggledDark)
        _ = slateCard.body

        var didReset = false
        let errorBanner = BoardSurfaceTexturePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
