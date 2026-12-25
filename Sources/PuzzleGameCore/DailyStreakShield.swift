import Foundation

public enum DailyStreakShieldError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case noShieldsAvailable
    case inventoryFull
    case alreadyProtectedToday
}

public struct DailyStreakShieldSnapshot: Codable, Equatable, Sendable {
    public var availableShields: Int
    public var maxShields: Int
    public var lastProtectedDateKey: String?
    public var totalShieldsUsed: Int

    public init(
        availableShields: Int = 1,
        maxShields: Int = 3,
        lastProtectedDateKey: String? = nil,
        totalShieldsUsed: Int = 0
    ) {
        self.maxShields = max(1, maxShields)
        self.availableShields = min(self.maxShields, max(0, availableShields))
        self.lastProtectedDateKey = lastProtectedDateKey
        self.totalShieldsUsed = max(0, totalShieldsUsed)
    }

    public var isFull: Bool {
        availableShields >= maxShields
    }

    public var canUseShield: Bool {
        availableShields > 0
    }

    public func isProtected(on dateKey: String) -> Bool {
        lastProtectedDateKey == dateKey
    }
}

public protocol DailyStreakShieldStore {
    func load() throws -> DailyStreakShieldSnapshot?
    func save(_ snapshot: DailyStreakShieldSnapshot) throws
    func clear()
}

public final class InMemoryDailyStreakShieldStore: DailyStreakShieldStore {
    public var storedSnapshot: DailyStreakShieldSnapshot?
    public var shouldThrowCorrupted: Bool
    public var shouldThrowOnSave: Bool

    public init(
        storedSnapshot: DailyStreakShieldSnapshot? = nil,
        shouldThrowCorrupted: Bool = false,
        shouldThrowOnSave: Bool = false
    ) {
        self.storedSnapshot = storedSnapshot
        self.shouldThrowCorrupted = shouldThrowCorrupted
        self.shouldThrowOnSave = shouldThrowOnSave
    }

    public func load() throws -> DailyStreakShieldSnapshot? {
        if shouldThrowCorrupted {
            throw DailyStreakShieldError.corruptedData
        }
        return storedSnapshot
    }

    public func save(_ snapshot: DailyStreakShieldSnapshot) throws {
        if shouldThrowOnSave {
            throw DailyStreakShieldError.saveFailed
        }
        storedSnapshot = snapshot
    }

    public func clear() {
        storedSnapshot = nil
    }
}

public final class UserDefaultsDailyStreakShieldStore: DailyStreakShieldStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(userDefaults: UserDefaults = .standard, key: String = "puzzle_game.daily_streak_shield.v1") {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> DailyStreakShieldSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(DailyStreakShieldSnapshot.self, from: data)
        } catch {
            throw DailyStreakShieldError.corruptedData
        }
    }

    public func save(_ snapshot: DailyStreakShieldSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw DailyStreakShieldError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class DailyStreakShieldController {
    private let store: DailyStreakShieldStore
    public private(set) var snapshot: DailyStreakShieldSnapshot
    public private(set) var lastError: DailyStreakShieldError?

    public init(store: DailyStreakShieldStore, defaultMaxShields: Int = 3) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = DailyStreakShieldSnapshot(
                    availableShields: loaded.availableShields,
                    maxShields: loaded.maxShields,
                    lastProtectedDateKey: loaded.lastProtectedDateKey,
                    totalShieldsUsed: loaded.totalShieldsUsed
                )
            } else {
                self.snapshot = DailyStreakShieldSnapshot(availableShields: 1, maxShields: defaultMaxShields)
            }
            self.lastError = nil
        } catch let error as DailyStreakShieldError {
            self.snapshot = DailyStreakShieldSnapshot(availableShields: 1, maxShields: defaultMaxShields)
            self.lastError = error
        } catch {
            self.snapshot = DailyStreakShieldSnapshot(availableShields: 1, maxShields: defaultMaxShields)
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func earnShield() -> Bool {
        guard !snapshot.isFull else {
            lastError = .inventoryFull
            return false
        }
        var next = snapshot
        next.availableShields += 1
        return persist(next)
    }

    @discardableResult
    public func consumeShield(for dateKey: String) -> Bool {
        guard !snapshot.isProtected(on: dateKey) else {
            lastError = .alreadyProtectedToday
            return false
        }
        guard snapshot.canUseShield else {
            lastError = .noShieldsAvailable
            return false
        }
        var next = snapshot
        next.availableShields -= 1
        next.lastProtectedDateKey = dateKey
        next.totalShieldsUsed += 1
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = DailyStreakShieldSnapshot(availableShields: 1, maxShields: snapshot.maxShields)
        lastError = nil
    }

    private func persist(_ next: DailyStreakShieldSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as DailyStreakShieldError {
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

@available(macOS 11.0, iOS 14.0, *)
public struct DailyStreakShieldCardView: View {
    public let snapshot: DailyStreakShieldSnapshot
    public let error: DailyStreakShieldError?
    public let onUseShield: (() -> Void)?
    public let onReset: (() -> Void)?

    public init(
        snapshot: DailyStreakShieldSnapshot,
        error: DailyStreakShieldError? = nil,
        onUseShield: (() -> Void)? = nil,
        onReset: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.error = error
        self.onUseShield = onUseShield
        self.onReset = onReset
    }

    public var statusText: String {
        "Streak Shields: \(snapshot.availableShields)/\(snapshot.maxShields)"
    }

    public var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(statusText)
                    .font(.caption.weight(.semibold))
                if error == .corruptedData {
                    Text("Shield data could not be loaded.")
                        .font(.caption2)
                        .foregroundColor(.red)
                } else {
                    Text("Used total: \(snapshot.totalShieldsUsed)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            if error == .corruptedData, let onReset {
                Button("Reset", action: onReset)
                    .font(.caption2.weight(.semibold))
            } else if snapshot.canUseShield, let onUseShield {
                Button("Protect", action: onUseShield)
                    .font(.caption2.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(statusText)
    }
}
#endif
