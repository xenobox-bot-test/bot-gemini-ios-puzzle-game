import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleSettingsAccessibilityEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedStoreFallsBackToDefaultAccessibilityLabels() {
        let store = InMemoryPuzzleSettingsStore()
        store.storeRawData(Data("invalid-json".utf8))
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertEqual(viewModel.lastRestoreError, .corruptedData)
        XCTAssertEqual(
            view.settingsAccessibilitySummary,
            "Sound enabled, Haptics enabled, Reduced motion disabled, Theme: classic"
        )
        _ = view.body

        viewModel.send(.selectTheme(.highContrast))
        XCTAssertEqual(view.themePickerAccessibilityLabel, "Theme: highContrast")
        XCTAssertNil(viewModel.lastSaveError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testUnsupportedSchemaVersionFallsBackToDefaultAccessibilityLabels() throws {
        let store = InMemoryPuzzleSettingsStore()
        let payload = PersistedPuzzleSettings(
            schemaVersion: 99,
            settings: PuzzleSettings(
                soundEnabled: false,
                hapticsEnabled: false,
                reducedMotion: true,
                theme: .dark
            )
        )
        let data = try JSONEncoder().encode(payload)
        store.storeRawData(data)

        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertEqual(viewModel.lastRestoreError, .unsupportedSchemaVersion(99))
        XCTAssertEqual(
            view.settingsAccessibilitySummary,
            "Sound enabled, Haptics enabled, Reduced motion disabled, Theme: classic"
        )
        _ = view.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testFileBackedPersistenceRoundTripPreservesAccessibilityLabels() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("settings-a11y-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let fileURL = tempDir.appendingPathComponent("settings.json")

        let firstStore = FilePuzzleSettingsStore(fileURL: fileURL)
        let firstController = PuzzleSettingsController(store: firstStore)
        let firstViewModel = PuzzleSettingsViewModel(controller: firstController)
        firstViewModel.send(.toggleSound)
        firstViewModel.send(.toggleReducedMotion)
        firstViewModel.send(.selectTheme(.dark))
        XCTAssertNil(firstViewModel.lastSaveError)

        let secondStore = FilePuzzleSettingsStore(fileURL: fileURL)
        let secondController = PuzzleSettingsController(store: secondStore)
        let secondViewModel = PuzzleSettingsViewModel(controller: secondController)
        let reloadedView = PuzzleSettingsView(viewModel: secondViewModel)

        XCTAssertNil(secondViewModel.lastRestoreError)
        XCTAssertEqual(
            reloadedView.settingsAccessibilitySummary,
            "Sound disabled, Haptics enabled, Reduced motion enabled, Theme: dark"
        )
        _ = reloadedView.body
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testDailyStatsCardIntegrationAndResetCallback() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)
        let summary = DailyChallengeBadgeSummary(
            activeStreak: 3,
            longestStreak: 7,
            totalCompletedDays: 10,
            highestDailyScore: 2048,
            isCompletedToday: true
        )
        var resetCalled = false
        let view = PuzzleSettingsView(
            viewModel: viewModel,
            dailyBadgeSummary: summary,
            onResetDailyStats: { resetCalled = true }
        )

        let cardView = DailyChallengeStatsCardView(summary: summary, palette: view.activePalette)
        XCTAssertEqual(
            cardView.accessibilityLabel,
            "Daily Challenge Stats, Today cleared, Streak 3d, Longest 7d, Done 10, Best Score 2048"
        )
        XCTAssertEqual(view.resetDailyStatsButtonAccessibilityLabel, "Reset daily challenge stats")
        view.onResetDailyStats?()
        XCTAssertTrue(resetCalled)
        _ = view.body
    }
    #endif
}
