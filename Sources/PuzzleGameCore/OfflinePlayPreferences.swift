import Foundation

public enum OfflineCachePolicy: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case minimal
    case balanced
    case fullAssets

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .minimal:
            return "Minimal"
        case .balanced:
            return "Balanced"
        case .fullAssets:
            return "Full Assets"
        }
    }

    public var estimatedStorageMegabytes: Int {
        switch self {
        case .minimal:
            return 10
        case .balanced:
            return 45
        case .fullAssets:
            return 120
        }
    }
}

public enum OfflineReconnectBehavior: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case manualPrompt
    case autoUploadOnWiFi
    case autoUploadAlways

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .manualPrompt:
            return "Ask First"
        case .autoUploadOnWiFi:
            return "Auto Upload on Wi-Fi"
        case .autoUploadAlways:
            return "Auto Upload Always"
        }
    }
}

public enum OfflinePlayBounds {
    public static let minQueueLimit: Int = 10
    public static let maxQueueLimit: Int = 500
    public static let defaultQueueLimit: Int = 100

    public static func isValidQueueLimit(_ value: Int) -> Bool {
        value >= minQueueLimit && value <= maxQueueLimit
    }
}

public struct OfflinePlayPreferencesSnapshot: Codable, Equatable, Sendable {
    public let offlineModeEnabled: Bool
    public let cachePolicy: OfflineCachePolicy
    public let reconnectBehavior: OfflineReconnectBehavior
    public let queuePendingScores: Bool
    public let maxQueuedSubmissions: Int

    public init(
        offlineModeEnabled: Bool = false,
        cachePolicy: OfflineCachePolicy = .balanced,
        reconnectBehavior: OfflineReconnectBehavior = .autoUploadOnWiFi,
        queuePendingScores: Bool = true,
        maxQueuedSubmissions: Int = OfflinePlayBounds.defaultQueueLimit
    ) {
        self.offlineModeEnabled = offlineModeEnabled
        self.cachePolicy = cachePolicy
        self.reconnectBehavior = reconnectBehavior
        self.queuePendingScores = queuePendingScores
        self.maxQueuedSubmissions = min(
            OfflinePlayBounds.maxQueueLimit,
            max(OfflinePlayBounds.minQueueLimit, maxQueuedSubmissions)
        )
    }

    private enum CodingKeys: String, CodingKey {
        case offlineModeEnabled
        case cachePolicy
        case reconnectBehavior
        case queuePendingScores
        case maxQueuedSubmissions
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let limit = try container.decode(Int.self, forKey: .maxQueuedSubmissions)
        guard OfflinePlayBounds.isValidQueueLimit(limit) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxQueuedSubmissions,
                in: container,
                debugDescription: "maxQueuedSubmissions out of bounds"
            )
        }
        self.offlineModeEnabled = try container.decode(Bool.self, forKey: .offlineModeEnabled)
        self.cachePolicy = try container.decode(OfflineCachePolicy.self, forKey: .cachePolicy)
        self.reconnectBehavior = try container.decode(OfflineReconnectBehavior.self, forKey: .reconnectBehavior)
        self.queuePendingScores = try container.decode(Bool.self, forKey: .queuePendingScores)
        self.maxQueuedSubmissions = limit
    }

    public static let `default` = OfflinePlayPreferencesSnapshot()

    public func shouldAttemptNetworkSync(isOnline: Bool, isOnWiFi: Bool) -> Bool {
        guard !offlineModeEnabled, isOnline else {
            return false
        }
        switch reconnectBehavior {
        case .manualPrompt:
            return false
        case .autoUploadOnWiFi:
            return isOnWiFi
        case .autoUploadAlways:
            return true
        }
    }

    public var effectiveQueueLimit: Int {
        queuePendingScores ? maxQueuedSubmissions : 0
    }

    public func canQueueMoreSubmissions(currentQueuedCount: Int) -> Bool {
        guard currentQueuedCount >= 0 else {
            return false
        }
        return currentQueuedCount < effectiveQueueLimit
    }
}

public enum OfflinePlayPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case invalidQueueLimit(Int)
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved offline play preferences could not be read. Reset to defaults to continue."
        case .invalidQueueLimit(let limit):
            return "Queue limit \(limit) must be between \(OfflinePlayBounds.minQueueLimit) and \(OfflinePlayBounds.maxQueueLimit)."
        case .persistenceFailure(let detail):
            return "Could not save offline play preferences: \(detail)"
        }
    }
}

public protocol OfflinePlayPreferencesStore: AnyObject {
    func load() throws -> OfflinePlayPreferencesSnapshot?
    func save(_ snapshot: OfflinePlayPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryOfflinePlayPreferencesStore: OfflinePlayPreferencesStore {
    public var storedSnapshot: OfflinePlayPreferencesSnapshot?
    public var loadError: OfflinePlayPreferencesError?
    public var saveError: OfflinePlayPreferencesError?
    public var clearError: OfflinePlayPreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: OfflinePlayPreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> OfflinePlayPreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: OfflinePlayPreferencesSnapshot) throws {
        if let saveError {
            throw saveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        if let clearError {
            throw clearError
        }
        storedSnapshot = nil
    }
}

public final class UserDefaultsOfflinePlayPreferencesStore: OfflinePlayPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.offline_play_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> OfflinePlayPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(OfflinePlayPreferencesSnapshot.self, from: data)
        } catch {
            throw OfflinePlayPreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: OfflinePlayPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw OfflinePlayPreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class OfflinePlayPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: OfflinePlayPreferencesSnapshot
    @Published public private(set) var error: OfflinePlayPreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: OfflinePlayPreferencesStore

    public init(store: OfflinePlayPreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as OfflinePlayPreferencesError {
            self.snapshot = .default
            self.error = prefError
            if prefError == .corruptedData {
                self.isCorrupted = true
            }
        } catch {
            self.snapshot = .default
            self.error = .persistenceFailure(error.localizedDescription)
        }
    }

    @discardableResult
    public func setOfflineModeEnabled(_ enabled: Bool) -> Bool {
        update(
            OfflinePlayPreferencesSnapshot(
                offlineModeEnabled: enabled,
                cachePolicy: snapshot.cachePolicy,
                reconnectBehavior: snapshot.reconnectBehavior,
                queuePendingScores: snapshot.queuePendingScores,
                maxQueuedSubmissions: snapshot.maxQueuedSubmissions
            )
        )
    }

    @discardableResult
    public func setCachePolicy(_ policy: OfflineCachePolicy) -> Bool {
        update(
            OfflinePlayPreferencesSnapshot(
                offlineModeEnabled: snapshot.offlineModeEnabled,
                cachePolicy: policy,
                reconnectBehavior: snapshot.reconnectBehavior,
                queuePendingScores: snapshot.queuePendingScores,
                maxQueuedSubmissions: snapshot.maxQueuedSubmissions
            )
        )
    }

    @discardableResult
    public func setReconnectBehavior(_ behavior: OfflineReconnectBehavior) -> Bool {
        update(
            OfflinePlayPreferencesSnapshot(
                offlineModeEnabled: snapshot.offlineModeEnabled,
                cachePolicy: snapshot.cachePolicy,
                reconnectBehavior: behavior,
                queuePendingScores: snapshot.queuePendingScores,
                maxQueuedSubmissions: snapshot.maxQueuedSubmissions
            )
        )
    }

    @discardableResult
    public func setQueuePendingScores(_ enabled: Bool) -> Bool {
        update(
            OfflinePlayPreferencesSnapshot(
                offlineModeEnabled: snapshot.offlineModeEnabled,
                cachePolicy: snapshot.cachePolicy,
                reconnectBehavior: snapshot.reconnectBehavior,
                queuePendingScores: enabled,
                maxQueuedSubmissions: snapshot.maxQueuedSubmissions
            )
        )
    }

    @discardableResult
    public func setMaxQueuedSubmissions(_ limit: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard OfflinePlayBounds.isValidQueueLimit(limit) else {
            error = .invalidQueueLimit(limit)
            return false
        }
        return update(
            OfflinePlayPreferencesSnapshot(
                offlineModeEnabled: snapshot.offlineModeEnabled,
                cachePolicy: snapshot.cachePolicy,
                reconnectBehavior: snapshot.reconnectBehavior,
                queuePendingScores: snapshot.queuePendingScores,
                maxQueuedSubmissions: limit
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            isCorrupted = false
            return true
        } catch let prefError as OfflinePlayPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: OfflinePlayPreferencesSnapshot) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard next != snapshot else {
            return true
        }
        do {
            try store.save(next)
            snapshot = next
            error = nil
            return true
        } catch let prefError as OfflinePlayPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct OfflinePlayPreferencesErrorBannerView: View {
    public let error: OfflinePlayPreferencesError
    public let onReset: () -> Void

    public init(error: OfflinePlayPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(error.userMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
    }
}

public struct OfflinePlayPreferencesCardView: View {
    @ObservedObject private var controller: OfflinePlayPreferencesController

    public init(controller: OfflinePlayPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                OfflinePlayPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Offline Mode",
                isOn: Binding(
                    get: { controller.snapshot.offlineModeEnabled },
                    set: { _ = controller.setOfflineModeEnabled($0) }
                )
            )
            Picker(
                "Cache Policy",
                selection: Binding(
                    get: { controller.snapshot.cachePolicy },
                    set: { _ = controller.setCachePolicy($0) }
                )
            ) {
                ForEach(OfflineCachePolicy.allCases) { policy in
                    Text(policy.displayName).tag(policy)
                }
            }
            Picker(
                "On Reconnect",
                selection: Binding(
                    get: { controller.snapshot.reconnectBehavior },
                    set: { _ = controller.setReconnectBehavior($0) }
                )
            ) {
                ForEach(OfflineReconnectBehavior.allCases) { behavior in
                    Text(behavior.displayName).tag(behavior)
                }
            }
            Toggle(
                "Queue Pending Scores",
                isOn: Binding(
                    get: { controller.snapshot.queuePendingScores },
                    set: { _ = controller.setQueuePendingScores($0) }
                )
            )
            Stepper(
                "Max Queued Submissions: \(controller.snapshot.effectiveQueueLimit)",
                value: Binding(
                    get: { controller.snapshot.maxQueuedSubmissions },
                    set: { _ = controller.setMaxQueuedSubmissions($0) }
                ),
                in: OfflinePlayBounds.minQueueLimit...OfflinePlayBounds.maxQueueLimit,
                step: 10
            )
            .disabled(!controller.snapshot.queuePendingScores)
        }
    }
}
#endif
