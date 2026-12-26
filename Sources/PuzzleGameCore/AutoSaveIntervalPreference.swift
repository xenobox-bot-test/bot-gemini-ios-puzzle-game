import Foundation

public enum AutoSaveIntervalOption: String, Codable, Equatable, Sendable, CaseIterable {
    case everyMove
    case every5Seconds
    case every15Seconds
    case manual

    public var displayName: String {
        switch self {
        case .everyMove:
            return "Every move"
        case .every5Seconds:
            return "5s"
        case .every15Seconds:
            return "15s"
        case .manual:
            return "Manual"
        }
    }

    public var intervalSeconds: Int? {
        switch self {
        case .everyMove:
            return 0
        case .every5Seconds:
            return 5
        case .every15Seconds:
            return 15
        case .manual:
            return nil
        }
    }
}

public struct AutoSaveIntervalPreferenceSnapshot: Codable, Equatable, Sendable {
    public let interval: AutoSaveIntervalOption
    public let saveOnBackground: Bool

    public init(
        interval: AutoSaveIntervalOption = .everyMove,
        saveOnBackground: Bool = true
    ) {
        self.interval = interval
        self.saveOnBackground = saveOnBackground
    }

    public var statusLabel: String {
        switch interval {
        case .everyMove:
            return "Auto-save: Every move"
        case .every5Seconds:
            return "Auto-save: Every 5s"
        case .every15Seconds:
            return "Auto-save: Every 15s"
        case .manual:
            return saveOnBackground ? "Manual (save on exit)" : "Manual save only"
        }
    }
}

public enum AutoSaveIntervalPreferenceError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Auto-save interval preference could not be loaded."
        case .saveFailed:
            return "Auto-save interval preference could not be saved."
        }
    }
}

public protocol AutoSaveIntervalPreferenceStore {
    func load() throws -> AutoSaveIntervalPreferenceSnapshot
    func save(_ snapshot: AutoSaveIntervalPreferenceSnapshot) throws
    func clear()
}

public final class InMemoryAutoSaveIntervalPreferenceStore: AutoSaveIntervalPreferenceStore {
    private var snapshot: AutoSaveIntervalPreferenceSnapshot

    public init(initialSnapshot: AutoSaveIntervalPreferenceSnapshot = AutoSaveIntervalPreferenceSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> AutoSaveIntervalPreferenceSnapshot {
        snapshot
    }

    public func save(_ snapshot: AutoSaveIntervalPreferenceSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = AutoSaveIntervalPreferenceSnapshot()
    }
}

public final class UserDefaultsAutoSaveIntervalPreferenceStore: AutoSaveIntervalPreferenceStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.auto_save_interval_preference.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> AutoSaveIntervalPreferenceSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return AutoSaveIntervalPreferenceSnapshot()
        }
        do {
            return try decoder.decode(AutoSaveIntervalPreferenceSnapshot.self, from: data)
        } catch {
            throw AutoSaveIntervalPreferenceError.corruptedData
        }
    }

    public func save(_ snapshot: AutoSaveIntervalPreferenceSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw AutoSaveIntervalPreferenceError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class AutoSaveIntervalPreferenceController {
    private let store: AutoSaveIntervalPreferenceStore
    public private(set) var snapshot: AutoSaveIntervalPreferenceSnapshot
    public private(set) var lastError: AutoSaveIntervalPreferenceError?

    public init(store: AutoSaveIntervalPreferenceStore = InMemoryAutoSaveIntervalPreferenceStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as AutoSaveIntervalPreferenceError {
            self.snapshot = AutoSaveIntervalPreferenceSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = AutoSaveIntervalPreferenceSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectInterval(_ interval: AutoSaveIntervalOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.interval != interval else {
            return false
        }
        return persist(AutoSaveIntervalPreferenceSnapshot(
            interval: interval,
            saveOnBackground: snapshot.saveOnBackground
        ))
    }

    @discardableResult
    public func setSaveOnBackground(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.saveOnBackground != enabled else {
            return false
        }
        return persist(AutoSaveIntervalPreferenceSnapshot(
            interval: snapshot.interval,
            saveOnBackground: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = AutoSaveIntervalPreferenceSnapshot()
        lastError = nil
    }

    private func persist(_ updated: AutoSaveIntervalPreferenceSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as AutoSaveIntervalPreferenceError {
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

public enum AutoSaveIntervalPreferenceVisualState: String, Equatable, Sendable {
    case automatic
    case manual
}

@available(macOS 11.0, iOS 14.0, *)
public struct AutoSaveIntervalPreferenceCardView: View {
    public let snapshot: AutoSaveIntervalPreferenceSnapshot
    public let onSelectInterval: ((AutoSaveIntervalOption) -> Void)?
    public let onToggleSaveOnBackground: (() -> Void)?

    public init(
        snapshot: AutoSaveIntervalPreferenceSnapshot,
        onSelectInterval: ((AutoSaveIntervalOption) -> Void)? = nil,
        onToggleSaveOnBackground: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectInterval = onSelectInterval
        self.onToggleSaveOnBackground = onToggleSaveOnBackground
    }

    public var visualState: AutoSaveIntervalPreferenceVisualState {
        snapshot.interval == .manual ? .manual : .automatic
    }

    public var accessibilitySummary: String {
        let bgNote = snapshot.saveOnBackground ? "Saves on background." : "Does not save on background."
        return "\(snapshot.statusLabel). \(bgNote)"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.interval == .manual ? "externaldrive" : "arrow.triangle.2.circlepath")
                    .foregroundColor(snapshot.interval == .manual ? .secondary : .accentColor)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onToggleSaveOnBackground {
                    Button(snapshot.saveOnBackground ? "BG: On" : "BG: Off", action: onToggleSaveOnBackground)
                        .font(.caption2.weight(.semibold))
                }
            }
            if let onSelectInterval {
                HStack(spacing: 6) {
                    ForEach(AutoSaveIntervalOption.allCases, id: \.self) { option in
                        Button(option.displayName) {
                            onSelectInterval(option)
                        }
                        .font(.caption2.weight(snapshot.interval == option ? .bold : .regular))
                    }
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct AutoSaveIntervalPreferenceErrorBannerView: View {
    public let error: AutoSaveIntervalPreferenceError
    public let onReset: (() -> Void)?

    public init(error: AutoSaveIntervalPreferenceError, onReset: (() -> Void)? = nil) {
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
    }
}
#endif
