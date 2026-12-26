import Foundation

public struct HintQuotaConfig: Equatable, Codable, Sendable {
    public let maxHints: Int
    public let rechargeIntervalSeconds: TimeInterval

    public static let standard = HintQuotaConfig(
        maxHints: 5,
        rechargeIntervalSeconds: 300
    )

    public init(maxHints: Int, rechargeIntervalSeconds: TimeInterval) {
        self.maxHints = max(1, maxHints)
        self.rechargeIntervalSeconds = max(1, rechargeIntervalSeconds)
    }
}

public struct HintQuotaSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var availableHints: Int
    public let maxHints: Int
    public private(set) var lastRechargeAt: Date
    public private(set) var totalHintsUsed: Int

    public init(
        schemaVersion: Int = HintQuotaSnapshot.currentSchemaVersion,
        availableHints: Int? = nil,
        maxHints: Int = HintQuotaConfig.standard.maxHints,
        lastRechargeAt: Date = Date(),
        totalHintsUsed: Int = 0
    ) {
        let clampedMax = max(1, maxHints)
        self.schemaVersion = schemaVersion
        self.maxHints = clampedMax
        self.availableHints = min(clampedMax, max(0, availableHints ?? clampedMax))
        self.lastRechargeAt = lastRechargeAt
        self.totalHintsUsed = max(0, totalHintsUsed)
    }

    public var isFull: Bool {
        availableHints >= maxHints
    }

    public var canConsume: Bool {
        availableHints > 0
    }

    public mutating func refresh(at date: Date, config: HintQuotaConfig = .standard) {
        guard availableHints < maxHints else {
            lastRechargeAt = date
            return
        }
        let elapsed = date.timeIntervalSince(lastRechargeAt)
        guard elapsed >= config.rechargeIntervalSeconds else {
            return
        }
        let recharged = Int(elapsed / config.rechargeIntervalSeconds)
        guard recharged > 0 else {
            return
        }
        let newCount = min(maxHints, availableHints + recharged)
        availableHints = newCount
        if newCount >= maxHints {
            lastRechargeAt = date
        } else {
            lastRechargeAt = lastRechargeAt.addingTimeInterval(Double(recharged) * config.rechargeIntervalSeconds)
        }
    }

    @discardableResult
    public mutating func consume(at date: Date = Date(), config: HintQuotaConfig = .standard) -> Bool {
        refresh(at: date, config: config)
        guard availableHints > 0 else {
            return false
        }
        if availableHints == maxHints {
            lastRechargeAt = date
        }
        availableHints -= 1
        totalHintsUsed += 1
        return true
    }

    public mutating func grantBonus(_ amount: Int, at date: Date = Date()) {
        guard amount > 0 else {
            return
        }
        availableHints = min(maxHints, availableHints + amount)
        if availableHints >= maxHints {
            lastRechargeAt = date
        }
    }

    public mutating func refillAll(at date: Date = Date()) {
        availableHints = maxHints
        lastRechargeAt = date
    }

    public func secondsUntilNextHint(at date: Date, config: HintQuotaConfig = .standard) -> Int {
        guard availableHints < maxHints else {
            return 0
        }
        let elapsed = max(0, date.timeIntervalSince(lastRechargeAt))
        let pendingRecharges = Int(elapsed / config.rechargeIntervalSeconds)
        if availableHints + pendingRecharges >= maxHints {
            return 0
        }
        let modulo = elapsed.truncatingRemainder(dividingBy: config.rechargeIntervalSeconds)
        if elapsed > 0 && modulo == 0 {
            return 0
        }
        let remainder = config.rechargeIntervalSeconds - modulo
        return max(0, Int(ceil(remainder)))
    }
}

public enum HintQuotaError: Error, Equatable, Sendable {
    case exhausted
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .exhausted:
            return "No hints left right now. Wait for recharge to use another hint."
        case .unsupportedSchemaVersion(let version):
            return "Saved hint quota uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved hint quota could not be read."
        }
    }
}

public protocol HintQuotaStore {
    func load() throws -> HintQuotaSnapshot?
    func save(_ snapshot: HintQuotaSnapshot) throws
    func clear()
}

public final class InMemoryHintQuotaStore: HintQuotaStore {
    private var stored: HintQuotaSnapshot?

    public init(initialSnapshot: HintQuotaSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> HintQuotaSnapshot? {
        stored
    }

    public func save(_ snapshot: HintQuotaSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsHintQuotaStore: HintQuotaStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.hint_quota.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func load() throws -> HintQuotaSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: HintQuotaSnapshot
        do {
            decoded = try decoder.decode(HintQuotaSnapshot.self, from: data)
        } catch {
            throw HintQuotaError.corruptedData
        }
        guard decoded.schemaVersion == HintQuotaSnapshot.currentSchemaVersion else {
            throw HintQuotaError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: HintQuotaSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class HintQuotaController {
    private let store: HintQuotaStore
    public let config: HintQuotaConfig
    public private(set) var snapshot: HintQuotaSnapshot
    public private(set) var lastError: HintQuotaError?

    public init(
        store: HintQuotaStore = UserDefaultsHintQuotaStore(),
        config: HintQuotaConfig = .standard,
        referenceDate: Date = Date()
    ) {
        self.store = store
        self.config = config
        do {
            if var loaded = try store.load() {
                loaded.refresh(at: referenceDate, config: config)
                self.snapshot = loaded
            } else {
                self.snapshot = HintQuotaSnapshot(maxHints: config.maxHints, lastRechargeAt: referenceDate)
            }
            self.lastError = nil
        } catch let error as HintQuotaError {
            self.snapshot = HintQuotaSnapshot(maxHints: config.maxHints, lastRechargeAt: referenceDate)
            self.lastError = error
        } catch {
            self.snapshot = HintQuotaSnapshot(maxHints: config.maxHints, lastRechargeAt: referenceDate)
            self.lastError = .corruptedData
        }
    }

    public func refresh(at date: Date = Date()) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.refresh(at: date, config: config)
        if next != snapshot {
            persist(next)
        }
    }

    @discardableResult
    public func consumeHint(at date: Date = Date()) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        var next = snapshot
        guard next.consume(at: date, config: config) else {
            lastError = .exhausted
            return false
        }
        return persist(next)
    }

    public func grantBonusHints(_ amount: Int, at date: Date = Date()) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.grantBonus(amount, at: date)
        guard persist(next) else {
            return
        }
        if snapshot.canConsume && lastError == .exhausted {
            lastError = nil
        }
    }

    public func reset(at date: Date = Date()) {
        store.clear()
        snapshot = HintQuotaSnapshot(maxHints: config.maxHints, lastRechargeAt: date)
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: HintQuotaSnapshot) -> Bool {
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as HintQuotaError {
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
public struct HintQuotaBadgeView: View {
    public enum VisualState: Equatable, Sendable {
        case full
        case recharging
        case exhausted
    }

    public let snapshot: HintQuotaSnapshot
    public let countdownSeconds: Int

    public init(snapshot: HintQuotaSnapshot, countdownSeconds: Int = 0) {
        self.snapshot = snapshot
        self.countdownSeconds = max(0, countdownSeconds)
    }

    public var visualState: VisualState {
        if !snapshot.canConsume {
            return .exhausted
        }
        if !snapshot.isFull {
            return .recharging
        }
        return .full
    }

    public var accentColor: Color {
        switch visualState {
        case .full:
            return .blue
        case .recharging:
            return .green
        case .exhausted:
            return .orange
        }
    }

    public var quotaText: String {
        "\(snapshot.availableHints)/\(snapshot.maxHints)"
    }

    public var formattedCountdown: String? {
        guard !snapshot.isFull && countdownSeconds > 0 else {
            return nil
        }
        let minutes = countdownSeconds / 60
        let seconds = countdownSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    public var accessibilityLabel: String {
        if let formattedCountdown {
            return "\(snapshot.availableHints) of \(snapshot.maxHints) hints available, next hint in \(formattedCountdown)"
        }
        return "\(snapshot.availableHints) of \(snapshot.maxHints) hints available"
    }

    public var accessibilityHint: String {
        switch visualState {
        case .exhausted:
            return "Wait for hints to recharge before requesting another suggestion"
        case .recharging:
            return "Hints are recharging over time"
        case .full:
            return "Hint quota is full"
        }
    }

    public var body: some View {
        HStack(spacing: 6) {
            Image(systemName: snapshot.canConsume ? "lightbulb.fill" : "lightbulb.slash")
                .font(.caption.weight(.semibold))
                .foregroundColor(accentColor)
                .accessibilityHidden(true)
            Text(quotaText)
                .font(.caption.weight(.bold))
                .foregroundColor(accentColor)
                .lineLimit(1)
            if let formattedCountdown {
                Text(formattedCountdown)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(accentColor.opacity(0.14))
        .clipShape(Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(accessibilityHint))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct HintQuotaErrorBannerView: View {
    public let error: HintQuotaError
    public let onReset: (() -> Void)?

    public init(error: HintQuotaError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Hint quota error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore hint quota"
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
                    .accessibilityLabel("Reset hint quota")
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
