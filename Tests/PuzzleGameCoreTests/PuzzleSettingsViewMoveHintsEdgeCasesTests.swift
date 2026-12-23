import Foundation
import XCTest
@testable import PuzzleGameCore

final class PuzzleSettingsViewMoveHintsEdgeCasesTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testFileStoreRoundTripPersistsMoveHintsAndAccessibility() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-settings-move-hints-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appendingPathComponent("settings.json")

        let firstStore = FilePuzzleSettingsStore(fileURL: fileURL)
        let firstViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: firstStore))
        let firstView = PuzzleSettingsView(viewModel: firstViewModel)

        XCTAssertTrue(firstViewModel.settings.showMoveHints)
        XCTAssertEqual(firstView.moveHintsToggleAccessibilityLabel, "Move hints enabled")

        firstViewModel.toggleMoveHints()
        XCTAssertNil(firstViewModel.lastSaveError)
        XCTAssertFalse(firstViewModel.settings.showMoveHints)
        XCTAssertEqual(firstView.moveHintsToggleAccessibilityLabel, "Move hints disabled")
        XCTAssertEqual(firstView.moveHintsToggleAccessibilityHint, "Shows suggested move direction hints")

        let reloadedStore = FilePuzzleSettingsStore(fileURL: fileURL)
        let reloadedViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: reloadedStore))
        let reloadedView = PuzzleSettingsView(viewModel: reloadedViewModel)

        XCTAssertNil(reloadedViewModel.lastRestoreError)
        XCTAssertFalse(reloadedViewModel.settings.showMoveHints)
        XCTAssertEqual(reloadedView.moveHintsToggleAccessibilityLabel, "Move hints disabled")
        XCTAssertEqual(reloadedView.moveHintsToggleAccessibilityHint, "Shows suggested move direction hints")

        reloadedViewModel.send(.toggleMoveHints)
        let finalStore = FilePuzzleSettingsStore(fileURL: fileURL)
        let finalViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: finalStore))
        let finalView = PuzzleSettingsView(viewModel: finalViewModel)

        XCTAssertTrue(finalViewModel.settings.showMoveHints)
        XCTAssertEqual(finalView.moveHintsToggleAccessibilityLabel, "Move hints enabled")
        XCTAssertEqual(finalView.moveHintsToggleAccessibilityHint, "Hides suggested move direction hints")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testLegacyPayloadWithoutMoveHintsDefaultsToEnabled() {
        let store = InMemoryPuzzleSettingsStore()
        let legacyJSON = """
        {"schemaVersion":1,"settings":{"soundEnabled":false,"hapticsEnabled":true,"reducedMotion":true,"theme":"dark"}}
        """
        store.storeRawData(Data(legacyJSON.utf8))

        let viewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: store))
        let view = PuzzleSettingsView(viewModel: viewModel)

        XCTAssertNil(viewModel.lastRestoreError)
        XCTAssertFalse(viewModel.settings.soundEnabled)
        XCTAssertTrue(viewModel.settings.reducedMotion)
        XCTAssertEqual(viewModel.settings.theme, .dark)
        XCTAssertTrue(viewModel.settings.showMoveHints)
        XCTAssertEqual(view.moveHintsToggleAccessibilityLabel, "Move hints enabled")
        XCTAssertEqual(view.moveHintsToggleAccessibilityHint, "Hides suggested move direction hints")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedPayloadAndUnsupportedSchemaFallBackToEnabled() {
        let corruptedStore = InMemoryPuzzleSettingsStore()
        corruptedStore.storeRawData(Data("not-json".utf8))
        let corruptedViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: corruptedStore))
        let corruptedView = PuzzleSettingsView(viewModel: corruptedViewModel)

        XCTAssertEqual(corruptedViewModel.lastRestoreError, .corruptedData)
        XCTAssertTrue(corruptedViewModel.settings.showMoveHints)
        XCTAssertEqual(corruptedView.moveHintsToggleAccessibilityLabel, "Move hints enabled")
        XCTAssertEqual(corruptedView.moveHintsToggleAccessibilityHint, "Hides suggested move direction hints")

        let unsupportedStore = InMemoryPuzzleSettingsStore()
        let unsupportedJSON = """
        {"schemaVersion":99,"settings":{"soundEnabled":true,"hapticsEnabled":true,"reducedMotion":false,"theme":"classic","showMoveHints":false}}
        """
        unsupportedStore.storeRawData(Data(unsupportedJSON.utf8))
        let unsupportedViewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: unsupportedStore))
        let unsupportedView = PuzzleSettingsView(viewModel: unsupportedViewModel)

        XCTAssertEqual(unsupportedViewModel.lastRestoreError, .unsupportedSchemaVersion(99))
        XCTAssertTrue(unsupportedViewModel.settings.showMoveHints)
        XCTAssertEqual(unsupportedView.moveHintsToggleAccessibilityLabel, "Move hints enabled")
        XCTAssertEqual(unsupportedView.moveHintsToggleAccessibilityHint, "Hides suggested move direction hints")
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testRepeatedTogglesAndUnrelatedSettingChangesPreserveMoveHints() {
        let store = InMemoryPuzzleSettingsStore()
        let viewModel = PuzzleSettingsViewModel(controller: PuzzleSettingsController(store: store))
        let view = PuzzleSettingsView(viewModel: viewModel)

        viewModel.toggleMoveHints()
        viewModel.send(.toggleMoveHints)
        XCTAssertTrue(viewModel.settings.showMoveHints)
        XCTAssertEqual(view.moveHintsToggleAccessibilityLabel, "Move hints enabled")

        viewModel.toggleMoveHints()
        XCTAssertFalse(viewModel.settings.showMoveHints)
        XCTAssertEqual(view.moveHintsToggleAccessibilityLabel, "Move hints disabled")

        viewModel.send(.toggleSound)
        viewModel.send(.toggleHaptics)
        viewModel.send(.toggleReducedMotion)
        for theme in PuzzleTheme.allCases {
            viewModel.send(.selectTheme(theme))
            XCTAssertFalse(viewModel.settings.showMoveHints)
            XCTAssertEqual(view.moveHintsToggleAccessibilityLabel, "Move hints disabled")
            XCTAssertEqual(view.moveHintsToggleAccessibilityHint, "Shows suggested move direction hints")
        }
    }
    #endif
}
