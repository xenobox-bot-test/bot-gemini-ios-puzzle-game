import Foundation
import XCTest
@testable import PuzzleGameCore

#if canImport(Combine) && canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class PuzzleSettingsMoveHintsSummaryEdgeCasesTests: XCTestCase {
    func testFileStoreReloadPreservesSettingsSummaryIncludingMoveHints() {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("settings-summary-move-hints-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appendingPathComponent("settings.json")

        let firstViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: FilePuzzleSettingsStore(fileURL: fileURL))
        )
        firstViewModel.send(.toggleHaptics)
        firstViewModel.send(.selectTheme(.highContrast))
        firstViewModel.toggleMoveHints()

        let reloadedViewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: FilePuzzleSettingsStore(fileURL: fileURL))
        )
        let reloadedView = PuzzleSettingsView(viewModel: reloadedViewModel)

        XCTAssertEqual(
            reloadedView.settingsAccessibilitySummaryIncludingMoveHints,
            "Sound enabled, Haptics disabled, Reduced motion disabled, Theme: highContrast, Move hints disabled"
        )
    }

    func testLegacyPayloadDefaultsToMoveHintsEnabledInSummary() {
        let store = InMemoryPuzzleSettingsStore()
        let legacyJSON = """
        {"schemaVersion":1,"settings":{"soundEnabled":false,"hapticsEnabled":false,"reducedMotion":true,"theme":"dark"}}
        """
        store.storeRawData(Data(legacyJSON.utf8))

        let viewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: store))
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertNil(viewModel.lastRestoreError)
        XCTAssertEqual(
            view.settingsAccessibilitySummaryIncludingMoveHints,
            "Sound disabled, Haptics disabled, Reduced motion enabled, Theme: dark, Move hints enabled"
        )
    }

    func testCorruptedAndUnsupportedPayloadsFallBackToDefaultSummary() {
        let corruptedStore = InMemoryPuzzleSettingsStore()
        corruptedStore.storeRawData(Data("invalid-json".utf8))
        let corruptedViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: corruptedStore))
        let corruptedView = PuzzleSettingsView(viewModel: corruptedViewModel)

        XCTAssertEqual(corruptedViewModel.lastRestoreError, .corruptedData)
        XCTAssertEqual(
            corruptedView.settingsAccessibilitySummaryIncludingMoveHints,
            "Sound enabled, Haptics enabled, Reduced motion disabled, Theme: classic, Move hints enabled"
        )

        let unsupportedStore = InMemoryPuzzleSettingsStore()
        let unsupportedJSON = """
        {"schemaVersion":99,"settings":{"soundEnabled":false,"hapticsEnabled":false,"reducedMotion":true,"theme":"dark","showMoveHints":false}}
        """
        unsupportedStore.storeRawData(Data(unsupportedJSON.utf8))
        let unsupportedViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: unsupportedStore))
        let unsupportedView = PuzzleSettingsView(viewModel: unsupportedViewModel)

        XCTAssertEqual(unsupportedViewModel.lastRestoreError, .unsupportedSchemaVersion(99))
        XCTAssertEqual(
            unsupportedView.settingsAccessibilitySummaryIncludingMoveHints,
            "Sound enabled, Haptics enabled, Reduced motion disabled, Theme: classic, Move hints enabled"
        )
    }

    func testAllThemesKeepSummaryIncludingMoveHintsSynchronized() {
        let viewModel = PuzzleSettingsViewModel(
            controller: PuzzleSettingsController(store: InMemoryPuzzleSettingsStore())
        )
        let view = PuzzleSettingsView(viewModel: viewModel)
        viewModel.toggleMoveHints()

        for theme in PuzzleTheme.allCases {
            viewModel.send(.selectTheme(theme))
            XCTAssertEqual(
                view.settingsAccessibilitySummaryIncludingMoveHints,
                "\(view.settingsAccessibilitySummary), Move hints disabled"
            )
            XCTAssertTrue(view.settingsAccessibilitySummaryIncludingMoveHints.contains("Theme: \(theme.rawValue)"))
        }
    }
}
#endif
