import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardPaddingDensityPresetTests: XCTestCase {
    func testSnapshotPaddingGuardsAndStatusLabels() {
        let defaultSnapshot = BoardPaddingDensityPresetSnapshot()
        XCTAssertEqual(defaultSnapshot.density, .balanced)
        XCTAssertTrue(defaultSnapshot.compactOnSmallScreens)
        XCTAssertFalse(defaultSnapshot.mirrorInnerSpacing)
        XCTAssertEqual(defaultSnapshot.effectivePaddingPoints(isSmallScreen: false), 14.0)
        XCTAssertEqual(defaultSnapshot.effectivePaddingPoints(isSmallScreen: true), 10.0)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Balanced (small-compact)")

        let edgeToEdge = BoardPaddingDensityPresetSnapshot(
            density: .edgeToEdge,
            compactOnSmallScreens: true,
            mirrorInnerSpacing: false
        )
        XCTAssertEqual(edgeToEdge.effectivePaddingPoints(isSmallScreen: true), 2.0)

        let plainAiry = BoardPaddingDensityPresetSnapshot(
            density: .airy,
            compactOnSmallScreens: false,
            mirrorInnerSpacing: false
        )
        XCTAssertEqual(plainAiry.effectivePaddingPoints(isSmallScreen: true), 22.0)
        XCTAssertEqual(plainAiry.statusLabel, "Airy")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = BoardPaddingDensityPresetController()
        XCTAssertFalse(controller.selectDensity(.balanced))
        XCTAssertFalse(controller.setCompactOnSmallScreens(true))
        XCTAssertFalse(controller.setMirrorInnerSpacing(false))

        XCTAssertTrue(controller.selectDensity(.tight))
        XCTAssertTrue(controller.setMirrorInnerSpacing(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Tight (small-compact, mirrored)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "BoardPaddingDensityPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.board_padding_density_preset.v1"

        let store = UserDefaultsBoardPaddingDensityPresetStore(userDefaults: defaults, key: key)
        let controller = BoardPaddingDensityPresetController(store: store)
        XCTAssertTrue(controller.selectDensity(.airy))
        XCTAssertTrue(controller.setCompactOnSmallScreens(false))

        let reloaded = BoardPaddingDensityPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.density, .airy)
        XCTAssertFalse(reloaded.snapshot.compactOnSmallScreens)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = BoardPaddingDensityPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectDensity(.edgeToEdge))
        XCTAssertFalse(corrupted.setCompactOnSmallScreens(true))
        XCTAssertFalse(corrupted.setMirrorInnerSpacing(true))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, BoardPaddingDensityPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveBoardPaddingDensityPresetStore: BoardPaddingDensityPresetStore {
            private(set) var clearCount = 0
            private let snapshot = BoardPaddingDensityPresetSnapshot()

            func load() throws -> BoardPaddingDensityPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: BoardPaddingDensityPresetSnapshot) throws {
                throw BoardPaddingDensityPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveBoardPaddingDensityPresetStore()
        let controller = BoardPaddingDensityPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectDensity(.airy))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, BoardPaddingDensityPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let edgeCard = BoardPaddingDensityPresetCardView(
            snapshot: BoardPaddingDensityPresetSnapshot(density: .edgeToEdge, compactOnSmallScreens: false, mirrorInnerSpacing: false)
        )
        XCTAssertEqual(edgeCard.visualState, .compact)
        XCTAssertEqual(edgeCard.accessibilitySummary, "Board padding density: Edge to Edge")
        _ = edgeCard.body

        let balancedCard = BoardPaddingDensityPresetCardView(
            snapshot: BoardPaddingDensityPresetSnapshot(density: .balanced)
        )
        XCTAssertEqual(balancedCard.visualState, .regular)
        _ = balancedCard.body

        var selectedDensity: BoardPaddingDensityOption?
        var toggledCompact = false
        var toggledMirror = false
        let airyCard = BoardPaddingDensityPresetCardView(
            snapshot: BoardPaddingDensityPresetSnapshot(density: .airy, compactOnSmallScreens: true, mirrorInnerSpacing: true),
            onSelectDensity: { selectedDensity = $0 },
            onToggleCompactOnSmallScreens: { toggledCompact = true },
            onToggleMirrorInnerSpacing: { toggledMirror = true }
        )
        XCTAssertEqual(airyCard.visualState, .roomy)
        XCTAssertTrue(airyCard.accessibilitySummary.contains("Compact padding on small screens"))
        XCTAssertTrue(airyCard.accessibilitySummary.contains("Mirrored inner spacing enabled"))
        airyCard.onSelectDensity?(.tight)
        airyCard.onToggleCompactOnSmallScreens?()
        airyCard.onToggleMirrorInnerSpacing?()
        XCTAssertEqual(selectedDensity, .tight)
        XCTAssertTrue(toggledCompact)
        XCTAssertTrue(toggledMirror)
        _ = airyCard.body

        var didReset = false
        let errorBanner = BoardPaddingDensityPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
