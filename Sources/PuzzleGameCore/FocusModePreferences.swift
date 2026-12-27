import Foundation

public enum FocusModePreset: String, Codable, CaseIterable, Equatable, Sendable {
    case standard
    case zen
    case competition

    public var displayName: String {
        switch self {
        case .standard:
            return "Standard"
        case .zen:
            return "Zen"
        case .competition:
            return "Competition"
        }
    }
}

public struct FocusModeSnapshot: Codable, Equatable, Sendable {
    public let preset: FocusModePreset
    public let hideScoreDuringRun: Bool
    public let hideTimerDuringRun: Bool
    public let dimBackgroundChrome: Bool

    public init(
        preset: FocusModePreset = .standard,
        hideScoreDuringRun: Bool = false,
        hideTimerDuringRun: Bool = false,
        dimBackgroundChrome: Bool = false
    ) {
        self.preset = preset
        self.hideScoreDuringRun = hideScoreDuringRun
        self.hideTimerDuringRun = hideTimerDuringRun
        self.dimBackgroundChrome = dimBackgroundChrome
    }

    public static func forPreset(_ preset: FocusModePreset) -> FocusModeSnapshot {
        switch preset {
        case .standard:
            return FocusModeSnapshot(
                preset: .standard,
                hideScoreDuringRun: false,
                hideTimerDuringRun: false,
                dimBackgroundChrome: false
            )
        case .zen:
            return FocusModeSnapshot(
                preset: .zen,
                hideScoreDuringRun: true,
                hideTimerDuringRun: true,
                dimBackgroundChrome: true
            )
        case .competition:
            return FocusModeSnapshot(
                preset: .competition,
                hideScoreDuringRun: false,
                hideTimerDuringRun: false,
                dimBackgroundChrome: true
            )
        }
    }

    public var isAnyDistractionHidden: Bool {
        hideScoreDuringRun || hideTimerDuringRun || dimBackgroundChrome
    }
}

public enum FocusModeError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Focus mode preferences could not be loaded."
        case .saveFailed:
            return "Focus mode preferences could not be saved."
        }
    }
}

public protocol FocusModeStore {
    func load() throws -> FocusModeSnapshot
    func save(_ snapshot: FocusModeSnapshot) throws
    func clear()
}

public final class InMemoryFocusModeStore: FocusModeStore {
    private var snapshot: FocusModeSnapshot

    public init(initialSnapshot: FocusModeSnapshot = FocusModeSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> FocusModeSnapshot {
        snapshot
    }

    public func save(_ snapshot: FocusModeSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = FocusModeSnapshot()
    }
}

public final class UserDefaultsFocusModeStore: FocusModeStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.focus_mode.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> FocusModeSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return FocusModeSnapshot()
        }
        do {
            return try decoder.decode(FocusModeSnapshot.self, from: data)
        } catch {
            throw FocusModeError.corruptedData
        }
    }

    public func save(_ snapshot: FocusModeSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw FocusModeError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class FocusModeController {
    private let store: FocusModeStore
    public private(set) var snapshot: FocusModeSnapshot
    public private(set) var lastError: FocusModeError?

    public init(store: FocusModeStore = InMemoryFocusModeStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as FocusModeError {
            self.snapshot = FocusModeSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = FocusModeSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectPreset(_ preset: FocusModePreset) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let updated = FocusModeSnapshot.forPreset(preset)
        guard updated != snapshot else {
            return lastError == nil
        }
        return persist(updated)
    }

    @discardableResult
    public func toggleHideScore() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let updated = FocusModeSnapshot(
            preset: snapshot.preset,
            hideScoreDuringRun: !snapshot.hideScoreDuringRun,
            hideTimerDuringRun: snapshot.hideTimerDuringRun,
            dimBackgroundChrome: snapshot.dimBackgroundChrome
        )
        return persist(updated)
    }

    @discardableResult
    public func toggleHideTimer() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let updated = FocusModeSnapshot(
            preset: snapshot.preset,
            hideScoreDuringRun: snapshot.hideScoreDuringRun,
            hideTimerDuringRun: !snapshot.hideTimerDuringRun,
            dimBackgroundChrome: snapshot.dimBackgroundChrome
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = FocusModeSnapshot()
        lastError = nil
    }

    private func persist(_ updated: FocusModeSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as FocusModeError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum FocusModeVisualState: String, Equatable, Sendable {
    case standard
    case focused
}

@available(macOS 11.0, iOS 14.0, *)
public struct FocusModeCardView: View {
    public let snapshot: FocusModeSnapshot
    public let onSelectPreset: ((FocusModePreset) -> Void)?

    public init(snapshot: FocusModeSnapshot, onSelectPreset: ((FocusModePreset) -> Void)? = nil) {
        self.snapshot = snapshot
        self.onSelectPreset = onSelectPreset
    }

    public var visualState: FocusModeVisualState {
        snapshot.isAnyDistractionHidden ? .focused : .standard
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .standard:
            return "Focus mode standard, all overlays visible"
        case .focused:
            return "Focus mode \(snapshot.preset.displayName) active"
        }
    }

    public var accessibilityHintText: String {
        "Choose Standard, Zen, or Competition to adjust in-game overlays."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Focus Mode", systemImage: visualState == .focused ? "eye.slash.fill" : "eye")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(visualState == .focused ? .purple : .primary)
                Spacer()
                Text(snapshot.preset.displayName)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            if let onSelectPreset {
                HStack(spacing: 6) {
                    ForEach(FocusModePreset.allCases, id: \.self) { preset in
                        Button(preset.displayName) {
                            onSelectPreset(preset)
                        }
                        .font(.caption2.weight(preset == snapshot.preset ? .bold : .regular))
                    }
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct FocusModeErrorBannerView: View {
    public let error: FocusModeError
    public let onReset: (() -> Void)?

    public init(error: FocusModeError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(error.userFacingMessage))
        .accessibilityHint(Text("Activate Reset to restore standard focus settings."))
    }
}
#endif
