import Foundation

public struct LoginStreakRewardTier: Equatable, Codable, Sendable {
    public let dayNumber: Int
    public let coinAmount: Int
    public let bonusHintCount: Int

    public init(dayNumber: Int, coinAmount: Int, bonusHintCount: Int = 0) {
        self.dayNumber = min(7, max(1, dayNumber))
        self.coinAmount = max(0, coinAmount)
        self.bonusHintCount = max(0, bonusHintCount)
    }

    public static let standardTrack: [LoginStreakRewardTier] = [
        LoginStreakRewardTier(dayNumber: 1, coinAmount: 25),
        LoginStreakRewardTier(dayNumber: 2, coinAmount: 40),
        LoginStreakRewardTier(dayNumber: 3, coinAmount: 60, bonusHintCount: 1),
        LoginStreakRewardTier(dayNumber: 4, coinAmount: 80),
        LoginStreakRewardTier(dayNumber: 5, coinAmount: 100, bonusHintCount: 1),
        LoginStreakRewardTier(dayNumber: 6, coinAmount: 125),
        LoginStreakRewardTier(dayNumber: 7, coinAmount: 200, bonusHintCount: 2)
    ]

    public static func tier(forStreakDay streakDay: Int) -> LoginStreakRewardTier {
        let safeDay = max(1, streakDay)
        let index = (safeDay - 1) % standardTrack.count
        return standardTrack[index]
    }
}

public enum LoginStreakCalendar {
    public static func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }

    public static func dayKey(for date: Date) -> String {
        let calendar = utcCalendar()
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 1970
        let month = components.month ?? 1
        let day = components.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    public static func dayDifference(from earlierDayKey: String, to laterDayKey: String) -> Int? {
        guard let start = date(fromDayKey: earlierDayKey),
              let end = date(fromDayKey: laterDayKey) else {
            return nil
        }
        let calendar = utcCalendar()
        return calendar.dateComponents([.day], from: start, to: end).day
    }

    private static func date(fromDayKey key: String) -> Date? {
        let parts = key.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]) else {
            return nil
        }
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = 0
        components.minute = 0
        components.second = 0
        return utcCalendar().date(from: components)
    }
}

public struct LoginStreakRewardSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var currentStreak: Int
    public private(set) var bestStreak: Int
    public private(set) var lastClaimDayKey: String?
    public private(set) var totalClaims: Int

    public init(
        schemaVersion: Int = LoginStreakRewardSnapshot.currentSchemaVersion,
        currentStreak: Int = 0,
        bestStreak: Int = 0,
        lastClaimDayKey: String? = nil,
        totalClaims: Int = 0
    ) {
        self.schemaVersion = schemaVersion
        self.currentStreak = max(0, currentStreak)
        self.bestStreak = max(self.currentStreak, max(0, bestStreak))
        self.lastClaimDayKey = lastClaimDayKey
        self.totalClaims = max(0, totalClaims)
    }

    public func canClaim(on date: Date = Date()) -> Bool {
        let todayKey = LoginStreakCalendar.dayKey(for: date)
        guard let lastClaimDayKey else {
            return true
        }
        guard let diff = LoginStreakCalendar.dayDifference(from: lastClaimDayKey, to: todayKey) else {
            return true
        }
        return diff >= 1
    }

    public func nextRewardTier(on date: Date = Date()) -> LoginStreakRewardTier {
        let projectedDay = projectedStreakDay(on: date)
        return LoginStreakRewardTier.tier(forStreakDay: projectedDay)
    }

    public mutating func claim(on date: Date = Date()) -> LoginStreakRewardTier? {
        let todayKey = LoginStreakCalendar.dayKey(for: date)
        guard canClaim(on: date) else {
            return nil
        }
        let nextStreak = projectedStreakDay(on: date)
        currentStreak = nextStreak
        if nextStreak > bestStreak {
            bestStreak = nextStreak
        }
        lastClaimDayKey = todayKey
        totalClaims += 1
        return LoginStreakRewardTier.tier(forStreakDay: nextStreak)
    }

    private func projectedStreakDay(on date: Date) -> Int {
        let todayKey = LoginStreakCalendar.dayKey(for: date)
        guard let lastClaimDayKey,
              let diff = LoginStreakCalendar.dayDifference(from: lastClaimDayKey, to: todayKey) else {
            return 1
        }
        if diff == 1 {
            return currentStreak + 1
        }
        if diff == 0 {
            return max(1, currentStreak)
        }
        return 1
    }
}

public enum LoginStreakRewardError: Error, Equatable, Sendable {
    case alreadyClaimedToday
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .alreadyClaimedToday:
            return "Today's login reward has already been claimed."
        case .unsupportedSchemaVersion(let version):
            return "Saved login streak uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved login streak could not be read."
        }
    }
}

public protocol LoginStreakRewardStore {
    func load() throws -> LoginStreakRewardSnapshot?
    func save(_ snapshot: LoginStreakRewardSnapshot) throws
    func clear()
}

public final class InMemoryLoginStreakRewardStore: LoginStreakRewardStore {
    private var stored: LoginStreakRewardSnapshot?

    public init(initialSnapshot: LoginStreakRewardSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> LoginStreakRewardSnapshot? {
        stored
    }

    public func save(_ snapshot: LoginStreakRewardSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsLoginStreakRewardStore: LoginStreakRewardStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.login_streak.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> LoginStreakRewardSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: LoginStreakRewardSnapshot
        do {
            decoded = try decoder.decode(LoginStreakRewardSnapshot.self, from: data)
        } catch {
            throw LoginStreakRewardError.corruptedData
        }
        guard decoded.schemaVersion == LoginStreakRewardSnapshot.currentSchemaVersion else {
            throw LoginStreakRewardError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: LoginStreakRewardSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class LoginStreakRewardController {
    private let store: LoginStreakRewardStore
    public private(set) var snapshot: LoginStreakRewardSnapshot
    public private(set) var lastError: LoginStreakRewardError?

    public init(store: LoginStreakRewardStore = UserDefaultsLoginStreakRewardStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? LoginStreakRewardSnapshot()
            self.lastError = nil
        } catch let error as LoginStreakRewardError {
            self.snapshot = LoginStreakRewardSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = LoginStreakRewardSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func claimDailyReward(on date: Date = Date()) -> LoginStreakRewardTier? {
        guard lastError != .corruptedData else {
            return nil
        }
        var next = snapshot
        guard let tier = next.claim(on: date) else {
            lastError = .alreadyClaimedToday
            return nil
        }
        return persist(next) ? tier : nil
    }

    public func clearError() {
        guard lastError != .corruptedData else {
            return
        }
        lastError = nil
    }

    public func reset() {
        store.clear()
        snapshot = LoginStreakRewardSnapshot()
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: LoginStreakRewardSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as LoginStreakRewardError {
            lastError = error
            return false
        } catch {
            lastError = .corruptedData
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct LoginStreakCardView: View {
    public enum VisualState: Equatable, Sendable {
        case claimable
        case claimed
    }

    public let snapshot: LoginStreakRewardSnapshot
    public let referenceDate: Date
    public let onClaim: (() -> Void)?

    public init(
        snapshot: LoginStreakRewardSnapshot,
        referenceDate: Date = Date(),
        onClaim: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.referenceDate = referenceDate
        self.onClaim = onClaim
    }

    public var isClaimable: Bool {
        snapshot.canClaim(on: referenceDate)
    }

    public var visualState: VisualState {
        isClaimable ? .claimable : .claimed
    }

    public var nextTier: LoginStreakRewardTier {
        snapshot.nextRewardTier(on: referenceDate)
    }

    public var rewardText: String {
        if nextTier.bonusHintCount > 0 {
            return "+\(nextTier.coinAmount) coins · +\(nextTier.bonusHintCount) hint"
        }
        return "+\(nextTier.coinAmount) coins"
    }

    public var accessibilitySummary: String {
        let status = isClaimable ? "ready to claim" : "already claimed today"
        return "Day \(nextTier.dayNumber) streak reward, current \(snapshot.currentStreak), best \(snapshot.bestStreak), \(rewardText), \(status)"
    }

    public var accessibilityHint: String {
        isClaimable
            ? "Use Claim to collect today's streak reward"
            : "Return tomorrow to continue your streak"
    }

    public var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Day \(nextTier.dayNumber) Streak Reward")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                Text("Current: \(snapshot.currentStreak) · Best: \(snapshot.bestStreak) · \(rewardText)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 6)
            if let onClaim {
                Button(isClaimable ? "Claim" : "Claimed", action: onClaim)
                    .font(.caption.weight(.bold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(isClaimable ? Color.green.opacity(0.20) : Color.secondary.opacity(0.14))
                    .foregroundColor(isClaimable ? .green : .secondary)
                    .clipShape(Capsule())
                    .disabled(!isClaimable)
                    .accessibilityLabel(isClaimable ? "Claim daily streak reward" : "Daily streak reward already claimed")
            }
        }
        .padding(12)
        .background(visualState == .claimable ? Color.green.opacity(0.08) : Color.secondary.opacity(0.08))
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct LoginStreakErrorBannerView: View {
    public let error: LoginStreakRewardError
    public let onReset: (() -> Void)?

    public init(error: LoginStreakRewardError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Login streak error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore login streak rewards"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.orange)
                .padding(6)
                .background(Color.orange.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(error.userFacingMessage)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
            Spacer(minLength: 4)
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.orange.opacity(0.18))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
                    .accessibilityLabel("Reset login streak")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        )
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
