import Foundation
import XCTest
@testable import PuzzleGameCore

final class PauseOverlayStyleTests: XCTestCase {
    func testBackdropsSnapshotAndStatusLabels() {
        XCTAssertLessThan(PauseOverlayBackdrop.dimmed.backdropOpacity, PauseOverlayBackdrop.frosted.backdropOpacity)
        XCTAssertLessThan(PauseOverlayBackdrop.frosted.backdropOpacity, PauseOverlayBackdrop.solid.backdropOpacity)

        let defaultSnapshot = PauseOverlayStyleSnapshot()
        XCTAssertEqual(defaultSnapshot.backdrop, .frosted)
        XCTAssertTrue(defaultSnapshot.hideBoardTiles)
        XCTAssertTrue(defaultSnapshot.showSessionSummary)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Frosted (tiles hidden, summary)")

        let bareSnapshot = PauseOverlayStyleSnapshot(backdrop: .dimmed, hideBoardTiles: false, showSessionSummary: false)
        XCTAssertEqual(bareSnapshot.statusLabel, "Dimmed")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = PauseOverlayStyleController()
        XCTAssertFalse(controller.selectBackdrop(.frosted))
        XCTAssertFalse(controller.setHideBoardTiles(true))
        XCTAssertFalse(controller.setShowSessionSummary(true))

        XCTAssertTrue(controller.selectBackdrop(.solid))
        XCTAssertTrue(controller.setShowSessionSummary(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Solid (tiles hidden)")

        XCTAssertTrue(controller.setHideBoardTiles(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Solid")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "PauseOverlayStyleTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.pause_overlay_style.v1"

        let store = UserDefaultsPauseOverlayStyleStore(userDefaults: defaults, key: key)
        let controller = PauseOverlayStyleController(store: store)
        XCTAssertTrue(controller.selectBackdrop(.dimmed))
        XCTAssertTrue(controller.setHideBoardTiles(false))

        let reloaded = PauseOverlayStyleController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.backdrop, .dimmed)
        XCTAssertFalse(reloaded.snapshot.hideBoardTiles)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"backdrop":"glass","hideBoardTiles":true,"showSessionSummary":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = PauseOverlayStyleController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectBackdrop(.solid))
            XCTAssertFalse(corrupted.setHideBoardTiles(false))
            XCTAssertFalse(corrupted.setShowSessionSummary(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, PauseOverlayStyleSnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let translucentCard = PauseOverlayStyleCardView(
            snapshot: PauseOverlayStyleSnapshot(backdrop: .dimmed)
        )
        XCTAssertEqual(translucentCard.visualState, .translucent)
        _ = translucentCard.body

        let frostedCard = PauseOverlayStyleCardView(
            snapshot: PauseOverlayStyleSnapshot(backdrop: .frosted)
        )
        XCTAssertEqual(frostedCard.visualState, .frosted)
        _ = frostedCard.body

        var selectedBackdrop: PauseOverlayBackdrop?
        var toggledHide = false
        var toggledSummary = false
        let opaqueCard = PauseOverlayStyleCardView(
            snapshot: PauseOverlayStyleSnapshot(backdrop: .solid, hideBoardTiles: true, showSessionSummary: true),
            onSelectBackdrop: { selectedBackdrop = $0 },
            onToggleHideBoardTiles: { toggledHide = true },
            onToggleShowSessionSummary: { toggledSummary = true }
        )
        XCTAssertEqual(opaqueCard.visualState, .opaque)
        XCTAssertTrue(opaqueCard.accessibilitySummary.contains("Board tiles hidden while paused"))
        XCTAssertTrue(opaqueCard.accessibilitySummary.contains("Session summary shown"))
        opaqueCard.onSelectBackdrop?(.dimmed)
        opaqueCard.onToggleHideBoardTiles?()
        opaqueCard.onToggleShowSessionSummary?()
        XCTAssertEqual(selectedBackdrop, .dimmed)
        XCTAssertTrue(toggledHide)
        XCTAssertTrue(toggledSummary)
        _ = opaqueCard.body

        var didReset = false
        let errorBanner = PauseOverlayStyleErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSavePauseOverlayStyleStore: PauseOverlayStyleStore {
            private(set) var clearCount = 0
            private let snapshot = PauseOverlayStyleSnapshot()

            func load() throws -> PauseOverlayStyleSnapshot {
                snapshot
            }

            func save(_ snapshot: PauseOverlayStyleSnapshot) throws {
                throw PauseOverlayStyleError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSavePauseOverlayStyleStore()
        let controller = PauseOverlayStyleController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectBackdrop(.solid))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, PauseOverlayStyleSnapshot())
    }
}
