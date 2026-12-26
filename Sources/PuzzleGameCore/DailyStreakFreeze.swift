import Foundation

public struct DailyStreakFreezeSnapshot: Codable, Equatable, Sendable {
    public static let defaultMaxCharges: Int = 2

    public let availableCharges: Int
    public let maxCharges: Int
    public let usedCount: Int
    public let lastFrozenDateKey: String?

    public init(
        availableCharges: Int = 1,
        maxCharges: Int = Self.defaultMaxCharges,
        usedCount: Int = 0,
        lastFrozenDateKey: String? = nil
    ) {
        let safeMax = max(1, maxCharges)
        let safeAvailable = min(max(0, availableCharges), safeMax)
        let safeUsed = max(0, usedCount)
        self.availableCharges = safeAvailable
        self.maxCharges = safeMax
        self.usedCount = safeUsed
        let trimmed = lastFrozenDateKey?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.lastFrozenDateKey = (trimmed?.isEmpty == false) ? trimmed : nil
    }

    public var canFreeze: Bool {
        availableCharges > 0
    }

    public func isActive(on dateKey: String) -> Bool {
        let trimmed = dateKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return false
        }
        return lastFrozenDateKey == trimmed
    }

    public var statusLabel: String {
        "\(availableCharges)/\(maxCharges) freeze charges"
    }
}

public enum DailyStreakFreezeError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Daily streak freeze data could not be loaded."
        case .saveFailed:
            return "Daily streak freeze data could not be saved."
        }
    }
}

public protocol DailyStreakFreezeStore {
    func load() throws -> DailyStreakFreezeSnapshot
    func save(_ snapshot: DailyStreakFreezeSnapshot) throws
    func clear()
}

public final class InMemoryDailyStreakFreezeStore: DailyStreakFreezeStore {
    private var snapshot: DailyStreakFreezeSnapshot

    public init(initialSnapshot: DailyStreakFreezeSnapshot = DailyStreakFreezeSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> DailyStreakFreezeSnapshot {
        snapshot
    }

    public func save(_ snapshot: DailyStreakFreezeSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = DailyStreakFreezeSnapshot()
    }
}

public final class UserDefaultsDailyStreakFreezeStore: DailyStreakFreezeStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let availableCharges: Int
        let maxCharges: Int
        let usedCount: Int
        let lastFrozenDateKey: String?
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.daily_streak_freeze.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> DailyStreakFreezeSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return DailyStreakFreezeSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard raw.maxCharges >= 1,
                  raw.availableCharges >= 0,
                  raw.availableCharges <= raw.maxCharges,
                  raw.usedCount >= 0 else {
                throw DailyStreakFreezeError.corruptedData
            }
            return DailyStreakFreezeSnapshot(
                availableCharges: raw.availableCharges,
                maxCharges: raw.maxCharges,
                usedCount: raw.usedCount,
                lastFrozenDateKey: raw.lastFrozenDateKey
            )
        } catch let error as DailyStreakFreezeError {
            throw error
        } catch {
            throw DailyStreakFreezeError.corruptedData
        }
    }

    public func save(_ snapshot: DailyStreakFreezeSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw DailyStreakFreezeError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class DailyStreakFreezeController {
    private let store: DailyStreakFreezeStore
    public private(set) var snapshot: DailyStreakFreezeSnapshot
    public private(set) var lastError: DailyStreakFreezeError?

    public init(store: DailyStreakFreezeStore = InMemoryDailyStreakFreezeStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as DailyStreakFreezeError {
            self.snapshot = DailyStreakFreezeSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = DailyStreakFreezeSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func applyFreeze(dateKey: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmed = dateKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              snapshot.availableCharges > 0,
              snapshot.lastFrozenDateKey != trimmed else {
            return false
        }
        let updated = DailyStreakFreezeSnapshot(
            availableCharges: snapshot.availableCharges - 1,
            maxCharges: snapshot.maxCharges,
            usedCount: snapshot.usedCount + 1,
            lastFrozenDateKey: trimmed
        )
        return persist(updated)
    }

    @discardableResult
    public func grantCharge() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.availableCharges < snapshot.maxCharges else {
            return false
        }
        let updated = DailyStreakFreezeSnapshot(
            availableCharges: snapshot.availableCharges + 1,
            maxCharges: snapshot.maxCharges,
            usedCount: snapshot.usedCount,
            lastFrozenDateKey: snapshot.lastFrozenDateKey
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = DailyStreakFreezeSnapshot()
        lastError = nil
    }

    private func persist(_ updated: DailyStreakFreezeSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as DailyStreakFreezeError {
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

public enum DailyStreakFreezeVisualState: String, Equatable, Sendable {
    case ready
    case activeToday
    case empty
}

@available(macOS 11.0, iOS 14.0, *)
public struct DailyStreakFreezeCardView: View {
    public let snapshot: DailyStreakFreezeSnapshot
    public let currentDateKey: String
    public let onUseFreeze: (() -> Void)?

    public init(
        snapshot: DailyStreakFreezeSnapshot,
        currentDateKey: String,
        onUseFreeze: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.currentDateKey = currentDateKey
        self.onUseFreeze = onUseFreeze
    }

    public var visualState: DailyStreakFreezeVisualState {
        if snapshot.isActive(on: currentDateKey) {
            return .activeToday
        }
        return snapshot.canFreeze ? .ready : .empty
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .activeToday:
            return "Streak freeze active today. \(snapshot.availableCharges) of \(snapshot.maxCharges) charges remaining."
        case .ready:
            return "\(snapshot.availableCharges) of \(snapshot.maxCharges) streak freeze charges available."
        case .empty:
            return "No streak freeze charges remaining."
        }
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: visualState == .activeToday ? "snowflake.circle.fill" : "snowflake")
                .foregroundColor(visualState == .empty ? .secondary : .blue)
            VStack(alignment: .leading, spacing: 2) {
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                if visualState == .activeToday {
                    Text("Frozen today")
                        .font(.caption2)
                        .foregroundColor(.blue)
                } else if snapshot.usedCount > 0 {
                    Text("Used \(snapshot.usedCount) times")
                        .font(.caption2.monospacedDigit())
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            if visualState == .ready, let onUseFreeze {
                Button("Use Freeze", action: onUseFreeze)
                    .font(.caption2.weight(.semibold))
            }
        }
        .padding(10)
        .background(visualState == .activeToday ? Color.blue.opacity(0.12) : Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct DailyStreakFreezeErrorBannerView: View {
    public let error: DailyStreakFreezeError
    public let onReset: (() -> Void)?

    public init(error: DailyStreakFreezeError, onReset: (() -> Void)? = nil) {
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
