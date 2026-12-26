import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardBackgroundTexturePresetTests: XCTestCase {
    func testSnapshotOpacityAndStatusLabels() {
        let defaultSnapshot = BoardBackgroundTexturePresetSnapshot()
        XCTAssertEqual(defaultSnapshot.texture, .subtleNoise)
        XCTAssertTrue(defaultSnapshot.highContrastSoftening)
        XCTAssertTrue(defaultSnapshot.matchSystemAppearance)
        XCTAssertEqual(defaultSnapshot.effectiveTextureOpacity(), 0.08, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveTextureOpacity(isHighContrast: true), 0.04, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.effectiveTextureOpacity(isHighContrast: true, isDarkMode: true), 0.032, accuracy: 0.001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Subtle Noise (contrast-safe, auto)")

        let solid = BoardBackgroundTexturePresetSnapshot(texture: .solid, highContrastSoftening: true, matchSystemAppearance: true)
        XCTAssertFalse(solid.hasTexture)
        XCTAssertEqual(solid.effectiveTextureOpacity(isHighContrast: true, isDarkMode: true), 0.0)
        XCTAssertEqual(solid.statusLabel, "Solid")

        let plain = BoardBackgroundTexturePresetSnapshot(texture: .linen, highContrastSoftening: false, matchSystemAppearance: false)
        XCTAssertEqual(plain.statusLabel, "Linen")
        XCTAssertEqual(plain.effectiveTextureOpacity(isHighContrast: true, isDarkMode: true), 0.14, accuracy: 0.001)
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardBackgroundTexturePresetController()
        XCTAssertFalse(controller.selectTexture(.subtleNoise))
        XCTAssertFalse(controller.setHighContrastSoftening(true))
        XCTAssertFalse(controller.setMatchSystemAppearance(true))

        XCTAssertTrue(controller.selectTexture(.brushed))
        XCTAssertTrue(controller.setHighContrastSoftening(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Brushed (auto)")

        XCTAssertTrue(controller.selectTexture(.solid))
        XCTAssertFalse(controller.setHighContrastSoftening(true))
        XCTAssertFalse(controller.setMatchSystemAppearance(false))
        XCTAssertFalse(controller.snapshot.highContrastSoftening)
        XCTAssertTrue(controller.snapshot.matchSystemAppearance)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardBackgroundTexturePresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_background_texture_preset.v1"

        let store = UserDefaultsBoardBackgroundTexturePresetStore(userDefaults: defaults, key: key)
        let controller = BoardBackgroundTexturePresetController(store: store)
        XCTAssertTrue(controller.selectTexture(.linen))
        XCTAssertTrue(controller.setMatchSystemAppearance(false))

        let reloaded = BoardBackgroundTexturePresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.texture, .linen)
        XCTAssertFalse(reloaded.snapshot.matchSystemAppearance)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardBackgroundTexturePresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectTexture(.solid))
        XCTAssertFalse(corrupted.setHighContrastSoftening(false))
        XCTAssertFalse(corrupted.setMatchSystemAppearance(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardBackgroundTexturePresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardBackgroundTexturePresetStore: BoardBackgroundTexturePresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardBackgroundTexturePresetSnapshot()

            func load() throws -> BoardBackgroundTexturePresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardBackgroundTexturePresetSnapshot) throws {
                throw BoardBackgroundTexturePresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardBackgroundTexturePresetStore()
        let controller = BoardBackgroundTexturePresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectTexture(.brushed))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardBackgroundTexturePresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let solidCard = BoardBackgroundTexturePresetCardView(
            snapshot: BoardBackgroundTexturePresetSnapshot(texture: .solid)
        )
        XCTAssertEqual(solidCard.visualState, .solid)
        XCTAssertEqual(solidCard.contrastSafeButtonLabel, "Contrast Safe: Disabled")
        XCTAssertEqual(solidCard.autoMatchButtonLabel, "Auto Match: Disabled")
        XCTAssertEqual(solidCard.accessibilitySummary, "Board background texture: Solid")
        _ = solidCard.body

        let texturedCard = BoardBackgroundTexturePresetCardView(
            snapshot: BoardBackgroundTexturePresetSnapshot(texture: .linen)
        )
        XCTAssertEqual(texturedCard.visualState, .textured)
        XCTAssertEqual(texturedCard.contrastSafeButtonLabel, "Contrast Safe: On")
        XCTAssertEqual(texturedCard.autoMatchButtonLabel, "Auto Match: On")
        _ = texturedCard.body

        var selectedTexture: BoardBackgroundTexture?
        var toggledContrast = false
        var toggledAuto = false
        let brushedCard = BoardBackgroundTexturePresetCardView(
            snapshot: BoardBackgroundTexturePresetSnapshot(texture: .brushed, highContrastSoftening: true, matchSystemAppearance: true),
            onSelectTexture: { selectedTexture = $0 },
            onToggleHighContrastSoftening: { toggledContrast = true },
            onToggleMatchSystemAppearance: { toggledAuto = true }
        )
        XCTAssertEqual(brushedCard.visualState, .pronounced)
        XCTAssertEqual(brushedCard.contrastSafeButtonLabel, "Contrast Safe: On")
        XCTAssertEqual(brushedCard.autoMatchButtonLabel, "Auto Match: On")
        XCTAssertTrue(brushedCard.accessibilitySummary.contains("High-contrast softening enabled"))
        XCTAssertTrue(brushedCard.accessibilitySummary.contains("System appearance matching enabled"))
        brushedCard.onSelectTexture?(.linen)
        brushedCard.onToggleHighContrastSoftening?()
        brushedCard.onToggleMatchSystemAppearance?()
        XCTAssertEqual(selectedTexture, .linen)
        XCTAssertTrue(toggledContrast)
        XCTAssertTrue(toggledAuto)
        _ = brushedCard.body

        var didReset = false
        let errorBanner = BoardBackgroundTexturePresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
