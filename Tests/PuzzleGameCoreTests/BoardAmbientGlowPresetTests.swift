import XCTest
@testable import PuzzleGameCore

final class BoardAmbientGlowPresetTests: XCTestCase {
    func testSnapshotMetricsGuardsAndStatusLabels() {
        let defaultSnapshot = BoardAmbientGlowPresetSnapshot()
        XCTAssertTrue(defaultSnapshot.isEnabled)
        XCTAssertEqual(defaultSnapshot.style, .soft)
        XCTAssertEqual(defaultSnapshot.effectiveGlowIntensity(), 0.12, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGlowIntensity(isExpanded: true), 0.138, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.effectiveGlowIntensity(isDarkMode: true), 0.078, accuracy: 0.0001)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Soft (tiered, dark-soft)")

        let offSnapshot = BoardAmbientGlowPresetSnapshot(
            style: .off,
            followScoreTier: true,
            softenInDarkMode: true
        )
        XCTAssertFalse(offSnapshot.isEnabled)
        XCTAssertEqual(offSnapshot.effectiveGlowIntensity(isExpanded: true, isDarkMode: true), 0.0, accuracy: 0.0001)
        XCTAssertEqual(offSnapshot.statusLabel, "Off")

        let maxPlain = BoardAmbientGlowPresetSnapshot(
            style: .vivid,
            followScoreTier: false,
            softenInDarkMode: false
        )
        XCTAssertEqual(maxPlain.effectiveGlowIntensity(isExpanded: true, isDarkMode: true), 0.34, accuracy: 0.0001)
        XCTAssertEqual(maxPlain.statusLabel, "Vivid")

        let maxScaled = BoardAmbientGlowPresetSnapshot(
            style: .vivid,
            followScoreTier: true,
            softenInDarkMode: false
        )
        let scaledValue = maxScaled.effectiveGlowIntensity(isExpanded: true)
        XCTAssertEqual(scaledValue, 0.391, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(scaledValue, 0.0)
        XCTAssertLessThanOrEqual(scaledValue, 1.0)
    }

    func testControllerTransitionsNoOpAndDisabledGuards() {
        let controller = BoardAmbientGlowPresetController()
        XCTAssertFalse(controller.selectStyle(.soft))
        XCTAssertFalse(controller.setFollowScoreTier(true))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))

        XCTAssertTrue(controller.selectStyle(.warm))
        XCTAssertTrue(controller.setSoftenInDarkMode(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Warm (tiered)")

        XCTAssertTrue(controller.selectStyle(.off))
        XCTAssertFalse(controller.setFollowScoreTier(false))
        XCTAssertFalse(controller.setSoftenInDarkMode(true))
        XCTAssertTrue(controller.snapshot.followScoreTier)
        XCTAssertFalse(controller.snapshot.softenInDarkMode)
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardAmbientGlowPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "puzzle_game.board_ambient_glow_preset.v1"
        let store = UserDefaultsBoardAmbientGlowPresetStore(userDefaults: defaults, key: key)
        let controller = BoardAmbientGlowPresetController(store: store)
        XCTAssertNil(controller.lastError)

        XCTAssertTrue(controller.selectStyle(.vivid))
        XCTAssertTrue(controller.setFollowScoreTier(false))
        let reloaded = BoardAmbientGlowPresetController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)

        let corruptedBytes = Data("corrupt-puzzle_game.board_ambient_glow_preset.v1".utf8)
        defaults.set(corruptedBytes, forKey: key)
        let corrupted = BoardAmbientGlowPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectStyle(.off))
        XCTAssertFalse(corrupted.setFollowScoreTier(true))
        XCTAssertFalse(corrupted.setSoftenInDarkMode(false))
        XCTAssertEqual(defaults.data(forKey: key), corruptedBytes)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardAmbientGlowPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingStore: BoardAmbientGlowPresetStore {
            func load() throws -> BoardAmbientGlowPresetSnapshot {
                BoardAmbientGlowPresetSnapshot()
            }
            func save(_ snapshot: BoardAmbientGlowPresetSnapshot) throws {
                throw BoardAmbientGlowPresetError.saveFailed
            }
            func clear() {}
        }

        let controller = BoardAmbientGlowPresetController(store: FailingStore())
        XCTAssertFalse(controller.selectStyle(.vivid))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, BoardAmbientGlowPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesLabelsAndErrorBanner() {
        let offCard = BoardAmbientGlowPresetCardView(
            snapshot: BoardAmbientGlowPresetSnapshot(style: .off, followScoreTier: true, softenInDarkMode: true)
        )
        XCTAssertEqual(offCard.visualState, .off)
        XCTAssertEqual(offCard.firstToggleButtonLabel, "Score Tier: Disabled")
        XCTAssertEqual(offCard.secondToggleButtonLabel, "Dark Soft: Disabled")
        XCTAssertEqual(offCard.accessibilitySummary, "Board ambient glow: Off")
        _ = offCard.body

        let lightCard = BoardAmbientGlowPresetCardView(
            snapshot: BoardAmbientGlowPresetSnapshot(style: .soft, followScoreTier: true, softenInDarkMode: false)
        )
        XCTAssertEqual(lightCard.visualState, .light)
        XCTAssertEqual(lightCard.firstToggleButtonLabel, "Score Tier: On")
        XCTAssertEqual(lightCard.secondToggleButtonLabel, "Dark Soft: Off")
        _ = lightCard.body

        var selected: BoardAmbientGlowStyle?
        let pronouncedCard = BoardAmbientGlowPresetCardView(
            snapshot: BoardAmbientGlowPresetSnapshot(style: .vivid, followScoreTier: false, softenInDarkMode: true),
            onSelectStyle: { selected = $0 }
        )
        XCTAssertEqual(pronouncedCard.visualState, .pronounced)
        pronouncedCard.onSelectStyle?(.warm)
        XCTAssertEqual(selected, .warm)
        _ = pronouncedCard.body

        var didReset = false
        let banner = BoardAmbientGlowPresetErrorBannerView(error: .corruptedData) { didReset = true }
        banner.onReset?()
        XCTAssertTrue(didReset)
        _ = banner.body
    }
    #endif
}
