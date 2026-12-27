import Foundation

public enum BackupReminderBounds {
    public static let minUnsavedGamesThreshold: Int = 1
    public static let maxUnsavedGamesThreshold: Int = 50

    public static func isValidUnsavedGamesThreshold(_ value: Int) -> Bool {
        value >= minUnsavedGamesThreshold && value <= maxUnsavedGamesThreshold
    }
}

public enum BackupReminderCadence: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case weekly
    case biweekly
    case monthly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .weekly:
            return "Weekly"
        case .biweekly:
            return "Every 2 Weeks"
        case .monthly:
            return "Monthly"
        }
    }

    public var intervalSeconds: TimeInterval {
        switch self {
        case .weekly:
            return 7 * 86_400
        case .biweekly:
            return 14 * 86_400
        case .monthly:
            return 30 * 86_400
        }
    }
}

public struct BackupReminderPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let cadence: BackupReminderCadence
    public let minimumUnsavedGames: Int
    public let respectQuietHours: Bool
    public let lastBackupTimestamp: TimeInterval?

    public init(
        enabled: Bool = true,
        cadence: BackupReminderCadence = .weekly,
        minimumUnsavedGames: Int = 5,
        respectQuietHours: Bool = true,
        lastBackupTimestamp: TimeInterval? = nil
    ) {
        self.enabled = enabled
        self.cadence = cadence
        self.minimumUnsavedGames = Swift.min(
            BackupReminderBounds.maxUnsavedGamesThreshold,
            Swift.max(BackupReminderBounds.minUnsavedGamesThreshold, minimumUnsavedGames)
        )
        self.respectQuietHours = respectQuietHours
        if let timestamp = lastBackupTimestamp, timestamp.isFinite, timestamp >= 0 {
            self.lastBackupTimestamp = timestamp
        } else {
            self.lastBackupTimestamp = nil
        }
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case cadence
        case minimumUnsavedGames
        case respectQuietHours
        case lastBackupTimestamp
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedThreshold = try container.decode(Int.self, forKey: .minimumUnsavedGames)
        guard BackupReminderBounds.isValidUnsavedGamesThreshold(decodedThreshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minimumUnsavedGames,
                in: container,
                debugDescription: "minimumUnsavedGames must be between 1 and 50"
            )
        }
        let decodedTimestamp = try container.decodeIfPresent(TimeInterval.self, forKey: .lastBackupTimestamp)
        if let timestamp = decodedTimestamp, (!timestamp.isFinite || timestamp < 0) {
            throw DecodingError.dataCorruptedError(
                forKey: .lastBackupTimestamp,
                in: container,
                debugDescription: "lastBackupTimestamp must be a non-negative finite value"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.cadence = try container.decode(BackupReminderCadence.self, forKey: .cadence)
        self.minimumUnsavedGames = decodedThreshold
        self.respectQuietHours = try container.decode(Bool.self, forKey: .respectQuietHours)
        self.lastBackupTimestamp = decodedTimestamp
    }

    public static let `default` = BackupReminderPreferencesSnapshot()

    public func shouldPromptBackup(
        now: TimeInterval,
        unsavedGames: Int,
        isQuietHours: Bool = false
    ) -> Bool {
        guard enabled,
              now.isFinite,
              unsavedGames >= minimumUnsavedGames else {
            return false
        }
        if respectQuietHours && isQuietHours {
            return false
        }
        guard let last = lastBackupTimestamp else {
            return true
        }
        return (now - last) >= cadence.intervalSeconds
    }
}

public enum BackupReminderPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load backup reminder preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save backup reminder preferences: \(detail)"
        case .corruptedData(let detail):
            return "Backup reminder preferences were corrupted: \(detail)"
        }
    }
}

public protocol BackupReminderPreferencesStore: AnyObject {
    func load() throws -> BackupReminderPreferencesSnapshot?
    func save(_ snapshot: BackupReminderPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryBackupReminderPreferencesStore: BackupReminderPreferencesStore {
    public private(set) var storedSnapshot: BackupReminderPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: BackupReminderPreferencesError?
    public var forcedSaveError: BackupReminderPreferencesError?

    public init(initialSnapshot: BackupReminderPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> BackupReminderPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: BackupReminderPreferencesSnapshot) throws {
        if let forcedSaveError {
            throw forcedSaveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        clearCallCount += 1
        storedSnapshot = nil
    }
}

public final class UserDefaultsBackupReminderPreferencesStore: BackupReminderPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.backupReminderPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> BackupReminderPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(BackupReminderPreferencesSnapshot.self, from: data)
        } catch {
            throw BackupReminderPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: BackupReminderPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw BackupReminderPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class BackupReminderPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BackupReminderPreferencesSnapshot
    @Published public private(set) var error: BackupReminderPreferencesError?

    private let store: BackupReminderPreferencesStore

    public init(store: BackupReminderPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as BackupReminderPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        apply(
            BackupReminderPreferencesSnapshot(
                enabled: enabled,
                cadence: snapshot.cadence,
                minimumUnsavedGames: snapshot.minimumUnsavedGames,
                respectQuietHours: snapshot.respectQuietHours,
                lastBackupTimestamp: snapshot.lastBackupTimestamp
            )
        )
    }

    @discardableResult
    public func setCadence(_ cadence: BackupReminderCadence) -> Bool {
        apply(
            BackupReminderPreferencesSnapshot(
                enabled: snapshot.enabled,
                cadence: cadence,
                minimumUnsavedGames: snapshot.minimumUnsavedGames,
                respectQuietHours: snapshot.respectQuietHours,
                lastBackupTimestamp: snapshot.lastBackupTimestamp
            )
        )
    }

    @discardableResult
    public func setMinimumUnsavedGames(_ count: Int) -> Bool {
        apply(
            BackupReminderPreferencesSnapshot(
                enabled: snapshot.enabled,
                cadence: snapshot.cadence,
                minimumUnsavedGames: count,
                respectQuietHours: snapshot.respectQuietHours,
                lastBackupTimestamp: snapshot.lastBackupTimestamp
            )
        )
    }

    @discardableResult
    public func setRespectQuietHours(_ respect: Bool) -> Bool {
        apply(
            BackupReminderPreferencesSnapshot(
                enabled: snapshot.enabled,
                cadence: snapshot.cadence,
                minimumUnsavedGames: snapshot.minimumUnsavedGames,
                respectQuietHours: respect,
                lastBackupTimestamp: snapshot.lastBackupTimestamp
            )
        )
    }

    @discardableResult
    public func markBackupCompleted(at timestamp: TimeInterval) -> Bool {
        apply(
            BackupReminderPreferencesSnapshot(
                enabled: snapshot.enabled,
                cadence: snapshot.cadence,
                minimumUnsavedGames: snapshot.minimumUnsavedGames,
                respectQuietHours: snapshot.respectQuietHours,
                lastBackupTimestamp: timestamp
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            return true
        } catch let prefError as BackupReminderPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }

    public func clearError() {
        error = nil
    }

    private func apply(_ candidate: BackupReminderPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as BackupReminderPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct BackupReminderPreferencesErrorBannerView: View {
    public let error: BackupReminderPreferencesError
    public let onReset: () -> Void

    public init(error: BackupReminderPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08))
        .cornerRadius(8)
    }
}

public struct BackupReminderPreferencesCardView: View {
    @ObservedObject private var controller: BackupReminderPreferencesController

    public init(controller: BackupReminderPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                BackupReminderPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Remind Me to Back Up Progress",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Reminder Cadence",
                selection: Binding(
                    get: { controller.snapshot.cadence },
                    set: { _ = controller.setCadence($0) }
                )
            ) {
                ForEach(BackupReminderCadence.allCases) { cadence in
                    Text(cadence.displayName).tag(cadence)
                }
            }
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Min Unsaved Games: \(controller.snapshot.minimumUnsavedGames)",
                value: Binding(
                    get: { controller.snapshot.minimumUnsavedGames },
                    set: { _ = controller.setMinimumUnsavedGames($0) }
                ),
                in: BackupReminderBounds.minUnsavedGamesThreshold...BackupReminderBounds.maxUnsavedGamesThreshold
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Respect Quiet Hours",
                isOn: Binding(
                    get: { controller.snapshot.respectQuietHours },
                    set: { _ = controller.setRespectQuietHours($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
