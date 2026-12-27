import Foundation

public enum SyncConflictResolution: String, Equatable, Sendable {
    case keepLocal
    case useRemote
    case promptUser
}

public enum SyncConflictPolicy: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case newestTimestamp
    case preferLocal
    case preferRemote
    case askUser

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .newestTimestamp:
            return "Newest"
        case .preferLocal:
            return "Local"
        case .preferRemote:
            return "Cloud"
        case .askUser:
            return "Ask"
        }
    }

    public func resolve(localTimestampMs: Int64, remoteTimestampMs: Int64) -> SyncConflictResolution {
        switch self {
        case .newestTimestamp:
            let localValid = localTimestampMs >= 0
            let remoteValid = remoteTimestampMs >= 0
            if !localValid && !remoteValid {
                return .promptUser
            }
            if !localValid {
                return .useRemote
            }
            if !remoteValid {
                return .keepLocal
            }
            if remoteTimestampMs > localTimestampMs {
                return .useRemote
            }
            if localTimestampMs > remoteTimestampMs {
                return .keepLocal
            }
            return .promptUser
        case .preferLocal:
            return .keepLocal
        case .preferRemote:
            return .useRemote
        case .askUser:
            return .promptUser
        }
    }
}

public enum SyncScope: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case progress
    case settings
    case achievements
    case dailyStreaks

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .progress:
            return "Progress"
        case .settings:
            return "Settings"
        case .achievements:
            return "Achievements"
        case .dailyStreaks:
            return "Daily Streaks"
        }
    }
}

public enum CloudSyncBounds {
    public static let minIntervalMinutes: Int = 5
    public static let maxIntervalMinutes: Int = 1_440

    public static func isValidIntervalMinutes(_ value: Int) -> Bool {
        value >= minIntervalMinutes && value <= maxIntervalMinutes
    }
}

public struct CloudSyncPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let wifiOnly: Bool
    public let conflictPolicy: SyncConflictPolicy
    public let includedScopes: Set<SyncScope>
    public let autoSyncIntervalMinutes: Int

    public init(
        isEnabled: Bool = true,
        wifiOnly: Bool = true,
        conflictPolicy: SyncConflictPolicy = .newestTimestamp,
        includedScopes: Set<SyncScope> = Set(SyncScope.allCases),
        autoSyncIntervalMinutes: Int = 30
    ) {
        self.isEnabled = isEnabled
        self.wifiOnly = wifiOnly
        self.conflictPolicy = conflictPolicy
        self.includedScopes = includedScopes
        self.autoSyncIntervalMinutes = autoSyncIntervalMinutes
    }

    public var isValid: Bool {
        guard CloudSyncBounds.isValidIntervalMinutes(autoSyncIntervalMinutes) else {
            return false
        }
        if isEnabled && includedScopes.isEmpty {
            return false
        }
        return true
    }

    public func shouldSyncNow(isOnWifi: Bool, isBatteryLow: Bool, elapsedMinutes: Int) -> Bool {
        guard isValid, isEnabled, !includedScopes.isEmpty, !isBatteryLow, elapsedMinutes >= 0 else {
            return false
        }
        if wifiOnly && !isOnWifi {
            return false
        }
        return elapsedMinutes >= autoSyncIntervalMinutes
    }
}

public enum CloudSyncPreferencesError: Error, Equatable, Sendable {
    case invalidInterval
    case emptyScopeSelection
    case corruptedData
    case persistenceFailure

    public var message: String {
        switch self {
        case .invalidInterval:
            return "Auto-sync interval must be between 5 and 1440 minutes."
        case .emptyScopeSelection:
            return "Keep at least one sync scope enabled while Cloud Sync is on."
        case .corruptedData:
            return "Saved cloud sync preferences are corrupted. Reset to restore editing."
        case .persistenceFailure:
            return "Unable to save cloud sync preferences."
        }
    }
}

public protocol CloudSyncPreferencesStore {
    func load() throws -> CloudSyncPreferencesSnapshot?
    func save(_ snapshot: CloudSyncPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryCloudSyncPreferencesStore: CloudSyncPreferencesStore {
    private var stored: CloudSyncPreferencesSnapshot?
    public var shouldFailLoad: Bool = false
    public var shouldFailSave: Bool = false
    public var shouldFailClear: Bool = false
    public private(set) var saveCallCount: Int = 0

    public init(initial: CloudSyncPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() throws -> CloudSyncPreferencesSnapshot? {
        if shouldFailLoad {
            throw CloudSyncPreferencesError.corruptedData
        }
        return stored
    }

    public func save(_ snapshot: CloudSyncPreferencesSnapshot) throws {
        if shouldFailSave {
            throw CloudSyncPreferencesError.persistenceFailure
        }
        guard snapshot.isValid else {
            throw CloudSyncPreferencesError.corruptedData
        }
        stored = snapshot
        saveCallCount += 1
    }

    public func clear() throws {
        if shouldFailClear {
            throw CloudSyncPreferencesError.persistenceFailure
        }
        stored = nil
    }
}

public final class UserDefaultsCloudSyncPreferencesStore: CloudSyncPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle.cloudSyncPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> CloudSyncPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        guard let decoded = try? decoder.decode(CloudSyncPreferencesSnapshot.self, from: data),
              decoded.isValid else {
            throw CloudSyncPreferencesError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: CloudSyncPreferencesSnapshot) throws {
        guard snapshot.isValid else {
            throw CloudSyncPreferencesError.corruptedData
        }
        guard let data = try? encoder.encode(snapshot) else {
            throw CloudSyncPreferencesError.persistenceFailure
        }
        userDefaults.set(data, forKey: key)
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class CloudSyncPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: CloudSyncPreferencesSnapshot
    @Published public private(set) var lastError: CloudSyncPreferencesError?

    private let store: CloudSyncPreferencesStore

    public init(store: CloudSyncPreferencesStore = InMemoryCloudSyncPreferencesStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.lastError = nil
            } else {
                self.snapshot = CloudSyncPreferencesSnapshot()
                self.lastError = nil
            }
        } catch let error as CloudSyncPreferencesError {
            self.snapshot = CloudSyncPreferencesSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = CloudSyncPreferencesSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        guard ensureEditable() else { return false }
        if enabled && snapshot.includedScopes.isEmpty {
            lastError = .emptyScopeSelection
            return false
        }
        let candidate = CloudSyncPreferencesSnapshot(
            isEnabled: enabled,
            wifiOnly: snapshot.wifiOnly,
            conflictPolicy: snapshot.conflictPolicy,
            includedScopes: snapshot.includedScopes,
            autoSyncIntervalMinutes: snapshot.autoSyncIntervalMinutes
        )
        return persist(candidate)
    }

    @discardableResult
    public func setWifiOnly(_ wifiOnly: Bool) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = CloudSyncPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            wifiOnly: wifiOnly,
            conflictPolicy: snapshot.conflictPolicy,
            includedScopes: snapshot.includedScopes,
            autoSyncIntervalMinutes: snapshot.autoSyncIntervalMinutes
        )
        return persist(candidate)
    }

    @discardableResult
    public func setConflictPolicy(_ policy: SyncConflictPolicy) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = CloudSyncPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            wifiOnly: snapshot.wifiOnly,
            conflictPolicy: policy,
            includedScopes: snapshot.includedScopes,
            autoSyncIntervalMinutes: snapshot.autoSyncIntervalMinutes
        )
        return persist(candidate)
    }

    @discardableResult
    public func setScope(_ scope: SyncScope, included: Bool) -> Bool {
        guard ensureEditable() else { return false }
        var updated = snapshot.includedScopes
        if included {
            updated.insert(scope)
        } else {
            updated.remove(scope)
        }
        if snapshot.isEnabled && updated.isEmpty {
            lastError = .emptyScopeSelection
            return false
        }
        let candidate = CloudSyncPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            wifiOnly: snapshot.wifiOnly,
            conflictPolicy: snapshot.conflictPolicy,
            includedScopes: updated,
            autoSyncIntervalMinutes: snapshot.autoSyncIntervalMinutes
        )
        return persist(candidate)
    }

    @discardableResult
    public func setAutoSyncIntervalMinutes(_ minutes: Int) -> Bool {
        guard ensureEditable() else { return false }
        guard CloudSyncBounds.isValidIntervalMinutes(minutes) else {
            lastError = .invalidInterval
            return false
        }
        let candidate = CloudSyncPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            wifiOnly: snapshot.wifiOnly,
            conflictPolicy: snapshot.conflictPolicy,
            includedScopes: snapshot.includedScopes,
            autoSyncIntervalMinutes: minutes
        )
        return persist(candidate)
    }

    public func resolveConflict(localTimestampMs: Int64, remoteTimestampMs: Int64) -> SyncConflictResolution {
        snapshot.conflictPolicy.resolve(localTimestampMs: localTimestampMs, remoteTimestampMs: remoteTimestampMs)
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = CloudSyncPreferencesSnapshot()
            lastError = nil
            return true
        } catch let error as CloudSyncPreferencesError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }

    private func ensureEditable() -> Bool {
        if lastError == .corruptedData {
            return false
        }
        return true
    }

    private func persist(_ candidate: CloudSyncPreferencesSnapshot) -> Bool {
        guard candidate != snapshot else {
            lastError = nil
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as CloudSyncPreferencesError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct CloudSyncPreferencesErrorBannerView: View {
    public let error: CloudSyncPreferencesError
    public let onReset: () -> Void

    public init(error: CloudSyncPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            if error == .corruptedData {
                Button("Reset", action: onReset)
                    .font(.footnote.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(8)
    }
}

public struct CloudSyncPreferencesCardView: View {
    @ObservedObject public var controller: CloudSyncPreferencesController

    public init(controller: CloudSyncPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cloud Sync")
                .font(.headline)

            if let error = controller.lastError {
                CloudSyncPreferencesErrorBannerView(error: error) {
                    controller.reset()
                }
            }

            Toggle(
                "Enable Cloud Sync",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Toggle(
                "Wi-Fi Only",
                isOn: Binding(
                    get: { controller.snapshot.wifiOnly },
                    set: { controller.setWifiOnly($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)

            Picker(
                "Conflict Policy",
                selection: Binding(
                    get: { controller.snapshot.conflictPolicy },
                    set: { controller.setConflictPolicy($0) }
                )
            ) {
                ForEach(SyncConflictPolicy.allCases) { policy in
                    Text(policy.displayName).tag(policy)
                }
            }
            .pickerStyle(.segmented)

            ForEach(SyncScope.allCases) { scope in
                Toggle(
                    scope.displayName,
                    isOn: Binding(
                        get: { controller.snapshot.includedScopes.contains(scope) },
                        set: { controller.setScope(scope, included: $0) }
                    )
                )
            }

            Stepper(
                "Interval: \(controller.snapshot.autoSyncIntervalMinutes) min",
                value: Binding(
                    get: { controller.snapshot.autoSyncIntervalMinutes },
                    set: { controller.setAutoSyncIntervalMinutes($0) }
                ),
                in: CloudSyncBounds.minIntervalMinutes...CloudSyncBounds.maxIntervalMinutes,
                step: 5
            )
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
