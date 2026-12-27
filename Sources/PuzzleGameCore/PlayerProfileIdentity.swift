import Foundation

public enum PlayerAvatarBadge: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case spark
    case leaf
    case shield
    case crown
    case comet
    case prism

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .spark:
            return "Spark"
        case .leaf:
            return "Leaf"
        case .shield:
            return "Shield"
        case .crown:
            return "Crown"
        case .comet:
            return "Comet"
        case .prism:
            return "Prism"
        }
    }

    public var symbolName: String {
        switch self {
        case .spark:
            return "sparkles"
        case .leaf:
            return "leaf.fill"
        case .shield:
            return "shield.fill"
        case .crown:
            return "crown.fill"
        case .comet:
            return "flame.fill"
        case .prism:
            return "diamond.fill"
        }
    }

    public var requiresUnlock: Bool {
        switch self {
        case .spark, .leaf:
            return false
        case .shield, .crown, .comet, .prism:
            return true
        }
    }

    public static var starterBadges: Set<PlayerAvatarBadge> {
        Set(allCases.filter { !$0.requiresUnlock })
    }
}

public enum PlayerProfileIdentityBounds {
    public static let minNicknameLength: Int = 2
    public static let maxNicknameLength: Int = 20

    public static func normalizeNickname(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return nil
        }
        guard trimmed.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) }) else {
            return nil
        }
        let collapsed = trimmed
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        guard collapsed.count >= minNicknameLength,
              collapsed.count <= maxNicknameLength else {
            return nil
        }
        return collapsed
    }
}

public struct PlayerProfileIdentitySnapshot: Codable, Equatable, Sendable {
    public let nickname: String
    public let avatarBadge: PlayerAvatarBadge
    public let unlockedBadges: Set<PlayerAvatarBadge>
    public let showOnLeaderboard: Bool

    public init(
        nickname: String = "Player",
        avatarBadge: PlayerAvatarBadge = .spark,
        unlockedBadges: Set<PlayerAvatarBadge> = PlayerAvatarBadge.starterBadges,
        showOnLeaderboard: Bool = true
    ) {
        self.nickname = nickname
        self.avatarBadge = avatarBadge
        self.unlockedBadges = unlockedBadges
        self.showOnLeaderboard = showOnLeaderboard
    }

    public var isValid: Bool {
        guard let normalized = PlayerProfileIdentityBounds.normalizeNickname(nickname),
              normalized == nickname else {
            return false
        }
        let effectiveUnlocked = unlockedBadges.union(PlayerAvatarBadge.starterBadges)
        return effectiveUnlocked.contains(avatarBadge)
    }

    public func isBadgeUnlocked(_ badge: PlayerAvatarBadge) -> Bool {
        !badge.requiresUnlock || unlockedBadges.contains(badge)
    }
}

public enum PlayerProfileIdentityError: Error, Equatable, Sendable {
    case invalidNickname
    case lockedBadge
    case corruptedData
    case persistenceFailure

    public var message: String {
        switch self {
        case .invalidNickname:
            return "Nickname must be 2-20 characters without control characters."
        case .lockedBadge:
            return "Unlock this badge before selecting it."
        case .corruptedData:
            return "Saved player profile is corrupted. Reset to restore editing."
        case .persistenceFailure:
            return "Unable to save player profile settings."
        }
    }
}

public protocol PlayerProfileIdentityStore {
    func load() throws -> PlayerProfileIdentitySnapshot?
    func save(_ snapshot: PlayerProfileIdentitySnapshot) throws
    func clear() throws
}

public final class InMemoryPlayerProfileIdentityStore: PlayerProfileIdentityStore {
    private var stored: PlayerProfileIdentitySnapshot?
    public var shouldFailLoad: Bool = false
    public var shouldFailSave: Bool = false
    public var shouldFailClear: Bool = false
    public private(set) var saveCallCount: Int = 0

    public init(initial: PlayerProfileIdentitySnapshot? = nil) {
        self.stored = initial
    }

    public func load() throws -> PlayerProfileIdentitySnapshot? {
        if shouldFailLoad {
            throw PlayerProfileIdentityError.corruptedData
        }
        return stored
    }

    public func save(_ snapshot: PlayerProfileIdentitySnapshot) throws {
        if shouldFailSave {
            throw PlayerProfileIdentityError.persistenceFailure
        }
        guard snapshot.isValid else {
            throw PlayerProfileIdentityError.corruptedData
        }
        stored = snapshot
        saveCallCount += 1
    }

    public func clear() throws {
        if shouldFailClear {
            throw PlayerProfileIdentityError.persistenceFailure
        }
        stored = nil
    }
}

public final class UserDefaultsPlayerProfileIdentityStore: PlayerProfileIdentityStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle.playerProfileIdentity.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> PlayerProfileIdentitySnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        guard let decoded = try? decoder.decode(PlayerProfileIdentitySnapshot.self, from: data),
              decoded.isValid else {
            throw PlayerProfileIdentityError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: PlayerProfileIdentitySnapshot) throws {
        guard snapshot.isValid else {
            throw PlayerProfileIdentityError.corruptedData
        }
        guard let data = try? encoder.encode(snapshot) else {
            throw PlayerProfileIdentityError.persistenceFailure
        }
        userDefaults.set(data, forKey: key)
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class PlayerProfileIdentityController: ObservableObject {
    @Published public private(set) var snapshot: PlayerProfileIdentitySnapshot
    @Published public private(set) var lastError: PlayerProfileIdentityError?

    private let store: PlayerProfileIdentityStore

    public init(store: PlayerProfileIdentityStore = InMemoryPlayerProfileIdentityStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.lastError = nil
            } else {
                self.snapshot = PlayerProfileIdentitySnapshot()
                self.lastError = nil
            }
        } catch let error as PlayerProfileIdentityError {
            self.snapshot = PlayerProfileIdentitySnapshot()
            self.lastError = error
        } catch {
            self.snapshot = PlayerProfileIdentitySnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setNickname(_ rawNickname: String) -> Bool {
        guard ensureEditable() else { return false }
        guard let normalized = PlayerProfileIdentityBounds.normalizeNickname(rawNickname) else {
            lastError = .invalidNickname
            return false
        }
        let candidate = PlayerProfileIdentitySnapshot(
            nickname: normalized,
            avatarBadge: snapshot.avatarBadge,
            unlockedBadges: snapshot.unlockedBadges,
            showOnLeaderboard: snapshot.showOnLeaderboard
        )
        return persist(candidate)
    }

    @discardableResult
    public func unlockBadge(_ badge: PlayerAvatarBadge) -> Bool {
        guard ensureEditable() else { return false }
        var updated = snapshot.unlockedBadges
        updated.insert(badge)
        let candidate = PlayerProfileIdentitySnapshot(
            nickname: snapshot.nickname,
            avatarBadge: snapshot.avatarBadge,
            unlockedBadges: updated,
            showOnLeaderboard: snapshot.showOnLeaderboard
        )
        return persist(candidate)
    }

    @discardableResult
    public func selectBadge(_ badge: PlayerAvatarBadge) -> Bool {
        guard ensureEditable() else { return false }
        guard snapshot.isBadgeUnlocked(badge) else {
            lastError = .lockedBadge
            return false
        }
        let candidate = PlayerProfileIdentitySnapshot(
            nickname: snapshot.nickname,
            avatarBadge: badge,
            unlockedBadges: snapshot.unlockedBadges,
            showOnLeaderboard: snapshot.showOnLeaderboard
        )
        return persist(candidate)
    }

    @discardableResult
    public func setShowOnLeaderboard(_ enabled: Bool) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = PlayerProfileIdentitySnapshot(
            nickname: snapshot.nickname,
            avatarBadge: snapshot.avatarBadge,
            unlockedBadges: snapshot.unlockedBadges,
            showOnLeaderboard: enabled
        )
        return persist(candidate)
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = PlayerProfileIdentitySnapshot()
            lastError = nil
            return true
        } catch let error as PlayerProfileIdentityError {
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

    private func persist(_ candidate: PlayerProfileIdentitySnapshot) -> Bool {
        guard candidate != snapshot else {
            lastError = nil
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as PlayerProfileIdentityError {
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

public struct PlayerProfileIdentityErrorBannerView: View {
    public let error: PlayerProfileIdentityError
    public let onReset: () -> Void

    public init(error: PlayerProfileIdentityError, onReset: @escaping () -> Void) {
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

public struct PlayerProfileIdentityCardView: View {
    @ObservedObject public var controller: PlayerProfileIdentityController

    public init(controller: PlayerProfileIdentityController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: controller.snapshot.avatarBadge.symbolName)
                    .font(.title2)
                Text(controller.snapshot.nickname)
                    .font(.headline)
            }

            if let error = controller.lastError {
                PlayerProfileIdentityErrorBannerView(error: error) {
                    controller.reset()
                }
            }

            Toggle(
                "Show on Leaderboard",
                isOn: Binding(
                    get: { controller.snapshot.showOnLeaderboard },
                    set: { controller.setShowOnLeaderboard($0) }
                )
            )
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
