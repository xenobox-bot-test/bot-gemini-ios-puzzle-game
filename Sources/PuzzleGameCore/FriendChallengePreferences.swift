import Foundation

public enum FriendChallengeBounds {
    public static let minActiveChallenges: Int = 1
    public static let maxActiveChallenges: Int = 20
    public static let minAutoDeclineHours: Int = 6
    public static let maxAutoDeclineHours: Int = 168

    public static func isValidActiveChallenges(_ value: Int) -> Bool {
        value >= minActiveChallenges && value <= maxActiveChallenges
    }

    public static func isValidAutoDeclineHours(_ value: Int) -> Bool {
        value >= minAutoDeclineHours && value <= maxAutoDeclineHours
    }
}

public enum ChallengeAcceptScope: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case friendsOnly
    case everyone
    case nobody

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .friendsOnly:
            return "Friends Only"
        case .everyone:
            return "Everyone"
        case .nobody:
            return "No One"
        }
    }
}

public struct FriendChallengePreferencesSnapshot: Codable, Equatable, Sendable {
    public let acceptScope: ChallengeAcceptScope
    public let maxActiveChallenges: Int
    public let autoDeclineAfterHours: Int
    public let shareBoardSeedOnInvite: Bool
    public let notifyOnChallengeResult: Bool

    public init(
        acceptScope: ChallengeAcceptScope = .friendsOnly,
        maxActiveChallenges: Int = 5,
        autoDeclineAfterHours: Int = 48,
        shareBoardSeedOnInvite: Bool = true,
        notifyOnChallengeResult: Bool = true
    ) {
        self.acceptScope = acceptScope
        self.maxActiveChallenges = Swift.min(
            FriendChallengeBounds.maxActiveChallenges,
            Swift.max(FriendChallengeBounds.minActiveChallenges, maxActiveChallenges)
        )
        self.autoDeclineAfterHours = Swift.min(
            FriendChallengeBounds.maxAutoDeclineHours,
            Swift.max(FriendChallengeBounds.minAutoDeclineHours, autoDeclineAfterHours)
        )
        self.shareBoardSeedOnInvite = shareBoardSeedOnInvite
        self.notifyOnChallengeResult = notifyOnChallengeResult
    }

    private enum CodingKeys: String, CodingKey {
        case acceptScope
        case maxActiveChallenges
        case autoDeclineAfterHours
        case shareBoardSeedOnInvite
        case notifyOnChallengeResult
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedActive = try container.decode(Int.self, forKey: .maxActiveChallenges)
        guard FriendChallengeBounds.isValidActiveChallenges(decodedActive) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxActiveChallenges,
                in: container,
                debugDescription: "maxActiveChallenges must be between 1 and 20"
            )
        }
        let decodedDecline = try container.decode(Int.self, forKey: .autoDeclineAfterHours)
        guard FriendChallengeBounds.isValidAutoDeclineHours(decodedDecline) else {
            throw DecodingError.dataCorruptedError(
                forKey: .autoDeclineAfterHours,
                in: container,
                debugDescription: "autoDeclineAfterHours must be between 6 and 168"
            )
        }
        self.acceptScope = try container.decode(ChallengeAcceptScope.self, forKey: .acceptScope)
        self.maxActiveChallenges = decodedActive
        self.autoDeclineAfterHours = decodedDecline
        self.shareBoardSeedOnInvite = try container.decode(Bool.self, forKey: .shareBoardSeedOnInvite)
        self.notifyOnChallengeResult = try container.decode(Bool.self, forKey: .notifyOnChallengeResult)
    }

    public static let `default` = FriendChallengePreferencesSnapshot()

    public func canAcceptChallenge(fromFriend: Bool, activeCount: Int) -> Bool {
        guard activeCount >= 0, activeCount < maxActiveChallenges else {
            return false
        }
        switch acceptScope {
        case .everyone:
            return true
        case .friendsOnly:
            return fromFriend
        case .nobody:
            return false
        }
    }

    public func shouldAutoDecline(ageHours: Int) -> Bool {
        ageHours >= autoDeclineAfterHours
    }
}

public enum FriendChallengePreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load friend challenge preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save friend challenge preferences: \(detail)"
        case .corruptedData(let detail):
            return "Friend challenge preferences were corrupted: \(detail)"
        }
    }
}

public protocol FriendChallengePreferencesStore: AnyObject {
    func load() throws -> FriendChallengePreferencesSnapshot?
    func save(_ snapshot: FriendChallengePreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryFriendChallengePreferencesStore: FriendChallengePreferencesStore {
    public private(set) var storedSnapshot: FriendChallengePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: FriendChallengePreferencesError?
    public var forcedSaveError: FriendChallengePreferencesError?

    public init(initialSnapshot: FriendChallengePreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> FriendChallengePreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: FriendChallengePreferencesSnapshot) throws {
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

public final class UserDefaultsFriendChallengePreferencesStore: FriendChallengePreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.friendChallengePreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> FriendChallengePreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(FriendChallengePreferencesSnapshot.self, from: data)
        } catch {
            throw FriendChallengePreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: FriendChallengePreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw FriendChallengePreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class FriendChallengePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: FriendChallengePreferencesSnapshot
    @Published public private(set) var error: FriendChallengePreferencesError?

    private let store: FriendChallengePreferencesStore

    public init(store: FriendChallengePreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as FriendChallengePreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setAcceptScope(_ scope: ChallengeAcceptScope) -> Bool {
        apply(
            FriendChallengePreferencesSnapshot(
                acceptScope: scope,
                maxActiveChallenges: snapshot.maxActiveChallenges,
                autoDeclineAfterHours: snapshot.autoDeclineAfterHours,
                shareBoardSeedOnInvite: snapshot.shareBoardSeedOnInvite,
                notifyOnChallengeResult: snapshot.notifyOnChallengeResult
            )
        )
    }

    @discardableResult
    public func setMaxActiveChallenges(_ count: Int) -> Bool {
        apply(
            FriendChallengePreferencesSnapshot(
                acceptScope: snapshot.acceptScope,
                maxActiveChallenges: count,
                autoDeclineAfterHours: snapshot.autoDeclineAfterHours,
                shareBoardSeedOnInvite: snapshot.shareBoardSeedOnInvite,
                notifyOnChallengeResult: snapshot.notifyOnChallengeResult
            )
        )
    }

    @discardableResult
    public func setAutoDeclineAfterHours(_ hours: Int) -> Bool {
        apply(
            FriendChallengePreferencesSnapshot(
                acceptScope: snapshot.acceptScope,
                maxActiveChallenges: snapshot.maxActiveChallenges,
                autoDeclineAfterHours: hours,
                shareBoardSeedOnInvite: snapshot.shareBoardSeedOnInvite,
                notifyOnChallengeResult: snapshot.notifyOnChallengeResult
            )
        )
    }

    @discardableResult
    public func setShareBoardSeedOnInvite(_ share: Bool) -> Bool {
        apply(
            FriendChallengePreferencesSnapshot(
                acceptScope: snapshot.acceptScope,
                maxActiveChallenges: snapshot.maxActiveChallenges,
                autoDeclineAfterHours: snapshot.autoDeclineAfterHours,
                shareBoardSeedOnInvite: share,
                notifyOnChallengeResult: snapshot.notifyOnChallengeResult
            )
        )
    }

    @discardableResult
    public func setNotifyOnChallengeResult(_ notify: Bool) -> Bool {
        apply(
            FriendChallengePreferencesSnapshot(
                acceptScope: snapshot.acceptScope,
                maxActiveChallenges: snapshot.maxActiveChallenges,
                autoDeclineAfterHours: snapshot.autoDeclineAfterHours,
                shareBoardSeedOnInvite: snapshot.shareBoardSeedOnInvite,
                notifyOnChallengeResult: notify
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
        } catch let prefError as FriendChallengePreferencesError {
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

    private func apply(_ candidate: FriendChallengePreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as FriendChallengePreferencesError {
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

public struct FriendChallengePreferencesErrorBannerView: View {
    public let error: FriendChallengePreferencesError
    public let onReset: () -> Void

    public init(error: FriendChallengePreferencesError, onReset: @escaping () -> Void) {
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

public struct FriendChallengePreferencesCardView: View {
    @ObservedObject private var controller: FriendChallengePreferencesController

    public init(controller: FriendChallengePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                FriendChallengePreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Accept Challenges From",
                selection: Binding(
                    get: { controller.snapshot.acceptScope },
                    set: { _ = controller.setAcceptScope($0) }
                )
            ) {
                ForEach(ChallengeAcceptScope.allCases) { scope in
                    Text(scope.displayName).tag(scope)
                }
            }
            Stepper(
                "Max Active Challenges: \(controller.snapshot.maxActiveChallenges)",
                value: Binding(
                    get: { controller.snapshot.maxActiveChallenges },
                    set: { _ = controller.setMaxActiveChallenges($0) }
                ),
                in: FriendChallengeBounds.minActiveChallenges...FriendChallengeBounds.maxActiveChallenges
            )
            .disabled(controller.snapshot.acceptScope == .nobody)
            Stepper(
                "Auto-Decline After: \(controller.snapshot.autoDeclineAfterHours)h",
                value: Binding(
                    get: { controller.snapshot.autoDeclineAfterHours },
                    set: { _ = controller.setAutoDeclineAfterHours($0) }
                ),
                in: FriendChallengeBounds.minAutoDeclineHours...FriendChallengeBounds.maxAutoDeclineHours,
                step: 6
            )
            .disabled(controller.snapshot.acceptScope == .nobody)
            Toggle(
                "Share Board Seed on Invite",
                isOn: Binding(
                    get: { controller.snapshot.shareBoardSeedOnInvite },
                    set: { _ = controller.setShareBoardSeedOnInvite($0) }
                )
            )
            Toggle(
                "Notify on Challenge Result",
                isOn: Binding(
                    get: { controller.snapshot.notifyOnChallengeResult },
                    set: { _ = controller.setNotifyOnChallengeResult($0) }
                )
            )
        }
    }
}
#endif
