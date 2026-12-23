import Foundation

public enum PuzzleSettingsAction: Equatable, Sendable {
    case toggleSound
    case toggleHaptics
    case toggleReducedMotion
    case toggleMoveHints
    case selectTheme(PuzzleTheme)
    case resetDefaults
}

public final class PuzzleSettingsController {
    private let store: PuzzleSettingsStore
    public private(set) var settings: PuzzleSettings
    public private(set) var lastRestoreError: PuzzleSettingsPersistenceError?
    public private(set) var lastSaveError: Error?

    public init(store: PuzzleSettingsStore) {
        self.store = store
        do {
            self.settings = try store.load() ?? .defaultSettings
            self.lastRestoreError = nil
        } catch let error as PuzzleSettingsPersistenceError {
            self.settings = .defaultSettings
            self.lastRestoreError = error
        } catch {
            self.settings = .defaultSettings
            self.lastRestoreError = .corruptedData
        }
        self.lastSaveError = nil
    }

    @discardableResult
    public func dispatch(_ action: PuzzleSettingsAction) -> PuzzleSettings {
        switch action {
        case .toggleSound:
            settings.toggleSound()
        case .toggleHaptics:
            settings.toggleHaptics()
        case .toggleReducedMotion:
            settings.toggleReducedMotion()
        case .toggleMoveHints:
            settings.toggleMoveHints()
        case .selectTheme(let theme):
            settings.selectTheme(theme)
        case .resetDefaults:
            settings = .defaultSettings
        }
        persistCurrentSettings()
        return settings
    }

    private func persistCurrentSettings() {
        do {
            try store.save(settings)
            lastSaveError = nil
        } catch {
            lastSaveError = error
        }
    }
}
