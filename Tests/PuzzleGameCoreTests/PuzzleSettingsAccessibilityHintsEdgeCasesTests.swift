import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleSettingsAccessibilityHintsEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedStoreFallsBackToDefaultAccessibilityHints() {
        let store = InMemoryPuzzleSettingsStore()
        store.storeRawData(Data("{broken".utf8))
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertEqual(viewModel.lastRestoreError, .corruptedData)
        XCTAssertEqual(view.soundToggleAccessibilityHint, "Disables move and merge sound effects")
        XCTAssertEqual(view.hapticsToggleAccessibilityHint, "Disables haptic feedback on moves")
        XCTAssertEqual(view.reducedMotionToggleAccessibilityHint, "Minimizes tile transition animations")
        _ = view.body

        viewModel.send(.toggleSound)
        XCTAssertNil(viewModel.lastSaveError)
        XCTAssertEqual(view.soundToggleAccessibilityHint, "Enables move and merge sound effects")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testUnsupportedSchemaVersionFallsBackToDefaultAccessibilityHints() throws {
        let store = InMemoryPuzzleSettingsStore()
        let payload = PersistedPuzzleSettings(
            schemaVersion: 42,
            settings: PuzzleSettings(
                soundEnabled: false,
                hapticsEnabled: false,
                reducedMotion: true,
                theme: .dark
            )
        )
        store.storeRawData(try JSONEncoder().encode(payload))

        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertEqual(viewModel.lastRestoreError, .unsupportedSchemaVersion(42))
        XCTAssertEqual(view.soundToggleAccessibilityHint, "Disables move and merge sound effects")
        XCTAssertEqual(view.hapticsToggleAccessibilityHint, "Disables haptic feedback on moves")
        XCTAssertEqual(view.reducedMotionToggleAccessibilityHint, "Minimizes tile transition animations")
        _ = view.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFileBackedPersistenceRoundTripPreservesAccessibilityHints() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("settings-hints-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let fileURL = tempDir.appendingPathComponent("settings.json")

        let firstStore = FilePuzzleSettingsStore(fileURL: fileURL)
        let firstViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: firstStore))
        firstViewModel.send(.toggleSound)
        firstViewModel.send(.toggleHaptics)
        firstViewModel.send(.toggleReducedMotion)
        XCTAssertNil(firstViewModel.lastSaveError)

        let secondStore = FilePuzzleSettingsStore(fileURL: fileURL)
        let secondViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: secondStore))
        let reloadedView = PuzzleSettingsView(viewModel: secondViewModel, onResetDailyStats: {})

        XCTAssertNil(secondViewModel.lastRestoreError)
        XCTAssertEqual(reloadedView.soundToggleAccessibilityHint, "Enables move and merge sound effects")
        XCTAssertEqual(reloadedView.hapticsToggleAccessibilityHint, "Enables haptic feedback on moves")
        XCTAssertEqual(reloadedView.reducedMotionToggleAccessibilityHint, "Restores animated tile transitions")
        XCTAssertEqual(
            reloadedView.resetDefaultsButtonAccessibilityHint,
            "Restores sound, haptics, reduced motion, and theme to defaults"
        )
        XCTAssertEqual(
            reloadedView.resetDailyStatsButtonAccessibilityHint,
            "Clears saved daily challenge streaks and best scores"
        )
        _ = reloadedView.body
    }
    #endif
}
