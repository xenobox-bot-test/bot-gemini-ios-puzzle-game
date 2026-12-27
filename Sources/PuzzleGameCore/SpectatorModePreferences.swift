import Foundation

public enum SpectatorModeBounds {
    public static let minBroadcastDelaySeconds: Int = 0
    public static let maxBroadcastDelaySeconds: Int = 120
    public static let defaultBroadcastDelaySeconds: Int = 15

    public static func isValidBroadcastDelaySeconds(_ value: Int) -> Bool {
        value >= minBroadcastDelaySeconds && value <= maxBroadcastDelaySeconds
    }

    public static func clampBroadcastDelaySeconds(_ value: Int) -> Int {
        Swift.min(maxBroadcastDelaySeconds, Swift.max(minBroadcastDelaySeconds, value))
    }
}

public enum SpectatorAccessScope: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case nobody
    case inviteCodeOnly
    case friendsOnly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .nobody:
            return "No One"
        case .inviteCodeOnly:
            return "Invite Code Only"
        case .friendsOnly:
            return "Friends Only"
        }
    }
}

public struct SpectatorModePreferencesSnapshot: Codable, Equatable, Sendable {
    public let allowSpectators: Bool
    public let accessScope: SpectatorAccessScope
    public let showMoveHistoryPanel: Bool
    public let broadcastDelaySeconds: Int

    public init(
        allowSpectators: Bool = false,
        accessScope: SpectatorAccessScope = .friendsOnly,
        showMoveHistoryPanel: Bool = true,
        broadcastDelaySeconds: Int = SpectatorModeBounds.defaultBroadcastDelaySeconds
    ) {
        self.allowSpectators = allowSpectators
        self.accessScope = accessScope
        self.showMoveHistoryPanel = showMoveHistoryPanel
        self.broadcastDelaySeconds = SpectatorModeBounds.clampBroadcastDelaySeconds(broadcastDelaySeconds)
    }

    private enum CodingKeys: String, CodingKey {
        case allowSpectators
        case accessScope
        case showMoveHistoryPanel
        case broadcastDelaySeconds
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedDelay = try container.decode(Int.self, forKey: .broadcastDelaySeconds)
        guard SpectatorModeBounds.isValidBroadcastDelaySeconds(decodedDelay) else {
            throw DecodingError.dataCorruptedError(
                forKey: .broadcastDelaySeconds,
                in: container,
                debugDescription: "broadcastDelaySeconds must be between 0 and 120"
            )
        }
        self.allowSpectators = try container.decode(Bool.self, forKey: .allowSpectators)
        self.accessScope = try container.decode(SpectatorAccessScope.self, forKey: .accessScope)
        self.showMoveHistoryPanel = try container.decode(Bool.self, forKey: .showMoveHistoryPanel)
        self.broadcastDelaySeconds = decodedDelay
    }

    public static let `default` = SpectatorModePreferencesSnapshot()

    public func canSpectate(isFriend: Bool, hasInviteCode: Bool) -> Bool {
        guard allowSpectators else {
            return false
        }
        switch accessScope {
        case .nobody:
            return false
        case .inviteCodeOnly:
            return hasInviteCode
        case .friendsOnly:
            return isFriend || hasInviteCode
        }
    }

    public var isRealTimeBroadcast: Bool {
        allowSpectators && accessScope != .nobody && broadcastDelaySeconds == 0
    }
}

public enum SpectatorModePreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load spectator mode preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save spectator mode preferences: \(detail)"
        case .corruptedData(let detail):
            return "Spectator mode preferences were corrupted: \(detail)"
        }
    }
}

public protocol SpectatorModePreferencesStore: AnyObject {
    func load() throws -> SpectatorModePreferencesSnapshot?
    func save(_ snapshot: SpectatorModePreferencesSnapshot) throws
    func clear() throws
}

public final class InMemorySpectatorModePreferencesStore: SpectatorModePreferencesStore {
    public private(set) var storedSnapshot: SpectatorModePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: SpectatorModePreferencesError?
    public var forcedSaveError: SpectatorModePreferencesError?

    public init(initialSnapshot: SpectatorModePreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> SpectatorModePreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: SpectatorModePreferencesSnapshot) throws {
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

public final class UserDefaultsSpectatorModePreferencesStore: SpectatorModePreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.spectatorModePreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> SpectatorModePreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(SpectatorModePreferencesSnapshot.self, from: data)
        } catch {
            throw SpectatorModePreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: SpectatorModePreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw SpectatorModePreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class SpectatorModePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SpectatorModePreferencesSnapshot
    @Published public private(set) var error: SpectatorModePreferencesError?

    private let store: SpectatorModePreferencesStore

    public init(store: SpectatorModePreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as SpectatorModePreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setAllowSpectators(_ allow: Bool) -> Bool {
        apply(
            SpectatorModePreferencesSnapshot(
                allowSpectators: allow,
                accessScope: snapshot.accessScope,
                showMoveHistoryPanel: snapshot.showMoveHistoryPanel,
                broadcastDelaySeconds: snapshot.broadcastDelaySeconds
            )
        )
    }

    @discardableResult
    public func setAccessScope(_ scope: SpectatorAccessScope) -> Bool {
        apply(
            SpectatorModePreferencesSnapshot(
                allowSpectators: snapshot.allowSpectators,
                accessScope: scope,
                showMoveHistoryPanel: snapshot.showMoveHistoryPanel,
                broadcastDelaySeconds: snapshot.broadcastDelaySeconds
            )
        )
    }

    @discardableResult
    public func setShowMoveHistoryPanel(_ show: Bool) -> Bool {
        apply(
            SpectatorModePreferencesSnapshot(
                allowSpectators: snapshot.allowSpectators,
                accessScope: snapshot.accessScope,
                showMoveHistoryPanel: show,
                broadcastDelaySeconds: snapshot.broadcastDelaySeconds
            )
        )
    }

    @discardableResult
    public func setBroadcastDelaySeconds(_ seconds: Int) -> Bool {
        apply(
            SpectatorModePreferencesSnapshot(
                allowSpectators: snapshot.allowSpectators,
                accessScope: snapshot.accessScope,
                showMoveHistoryPanel: snapshot.showMoveHistoryPanel,
                broadcastDelaySeconds: seconds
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
        } catch let prefError as SpectatorModePreferencesError {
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

    private func apply(_ candidate: SpectatorModePreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as SpectatorModePreferencesError {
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

public struct SpectatorModePreferencesErrorBannerView: View {
    public let error: SpectatorModePreferencesError
    public let onReset: () -> Void

    public init(error: SpectatorModePreferencesError, onReset: @escaping () -> Void) {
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

public struct SpectatorModePreferencesCardView: View {
    @ObservedObject private var controller: SpectatorModePreferencesController

    public init(controller: SpectatorModePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                SpectatorModePreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Allow Spectators",
                isOn: Binding(
                    get: { controller.snapshot.allowSpectators },
                    set: { _ = controller.setAllowSpectators($0) }
                )
            )
            Picker(
                "Who Can Watch",
                selection: Binding(
                    get: { controller.snapshot.accessScope },
                    set: { _ = controller.setAccessScope($0) }
                )
            ) {
                ForEach(SpectatorAccessScope.allCases) { scope in
                    Text(scope.displayName).tag(scope)
                }
            }
            .disabled(!controller.snapshot.allowSpectators)
            Stepper(
                "Broadcast Delay: \(controller.snapshot.broadcastDelaySeconds)s",
                value: Binding(
                    get: { controller.snapshot.broadcastDelaySeconds },
                    set: { _ = controller.setBroadcastDelaySeconds($0) }
                ),
                in: SpectatorModeBounds.minBroadcastDelaySeconds...SpectatorModeBounds.maxBroadcastDelaySeconds,
                step: 5
            )
            .disabled(!controller.snapshot.allowSpectators || controller.snapshot.accessScope == .nobody)
            Toggle(
                "Show Move History Panel",
                isOn: Binding(
                    get: { controller.snapshot.showMoveHistoryPanel },
                    set: { _ = controller.setShowMoveHistoryPanel($0) }
                )
            )
            .disabled(!controller.snapshot.allowSpectators || controller.snapshot.accessScope == .nobody)
        }
    }
}
#endif
