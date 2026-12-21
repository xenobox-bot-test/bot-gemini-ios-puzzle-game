import Foundation
import XCTest
@testable import PuzzleGameCore

private final class FailingPuzzleSettingsStore: PuzzleSettingsStore {
    var shouldFailSave: Bool
    var restoreError: PuzzleSettingsPersistenceError?
    var savedSettings: PuzzleSettings?

    init(shouldFailSave: Bool = false, restoreError: PuzzleSettingsPersistenceError? = nil) {
        self.shouldFailSave = shouldFailSave
        self.restoreError = restoreError
    }

    func save(_ settings: PuzzleSettings) throws {
        if shouldFailSave {
            throw NSError(domain: "FailingPuzzleSettingsStore", code: 1)
        }
        savedSettings = settings
    }

    func load() throws -> PuzzleSettings? {
        if let restoreError {
            throw restoreError
        }
        return savedSettings
    }

    func clear() throws {
        savedSettings = nil
    }
}

final class PuzzleSettingsIntegrationTests: XCTestCase {
    func testControllerRestoresExistingSettingsAndPersistsActions() throws {
        let store = InMemoryPuzzleSettingsStore()
        let initial = PuzzleSettings(soundEnabled: false, hapticsEnabled: true, reducedMotion: false, theme: .dark)
        try store.save(initial)

        let controller = PuzzleSettingsController(store: store)
        XCTAssertNil(controller.lastRestoreError)
        XCTAssertEqual(controller.settings, initial)

        let updated = controller.dispatch(.toggleHaptics)
        XCTAssertFalse(updated.hapticsEnabled)
        XCTAssertEqual(try store.load()?.hapticsEnabled, false)

        _ = controller.dispatch(.selectTheme(.highContrast))
        XCTAssertEqual(try store.load()?.theme, .highContrast)

        let reset = controller.dispatch(.resetDefaults)
        XCTAssertEqual(reset, .defaultSettings)
        XCTAssertEqual(try store.load(), .defaultSettings)
    }

    func testControllerFallsBackToDefaultsOnCorruptedStoreAndRecordsSaveFailure() {
        let store = FailingPuzzleSettingsStore(shouldFailSave: false, restoreError: .corruptedData)
        let controller = PuzzleSettingsController(store: store)
        XCTAssertEqual(controller.settings, .defaultSettings)
        XCTAssertEqual(controller.lastRestoreError, .corruptedData)

        store.shouldFailSave = true
        _ = controller.dispatch(.toggleSound)
        XCTAssertNotNil(controller.lastSaveError)
        XCTAssertFalse(controller.settings.soundEnabled)

        store.shouldFailSave = false
        _ = controller.dispatch(.toggleReducedMotion)
        XCTAssertNil(controller.lastSaveError)
        XCTAssertTrue(controller.settings.reducedMotion)
    }

    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testSettingsViewModelPublishesUpdatesAcrossActions() {
        let store = InMemoryPuzzleSettingsStore()
        let controller = PuzzleSettingsController(store: store)
        let viewModel = PuzzleSettingsViewModel(controller: controller)

        var themes: [PuzzleTheme] = []
        let cancellable = viewModel.$settings.sink { settings in
            themes.append(settings.theme)
        }
        defer { cancellable.cancel() }

        viewModel.send(.toggleSound)
        XCTAssertFalse(viewModel.settings.soundEnabled)
        viewModel.send(.selectTheme(.dark))
        XCTAssertEqual(viewModel.settings.theme, .dark)
        XCTAssertTrue(themes.contains(.dark))
    }
    #endif
}
