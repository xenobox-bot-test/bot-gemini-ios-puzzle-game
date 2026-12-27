import Foundation

public enum AdaptiveHintCooldownBounds {
    public static let baseCooldownRange = 5...60
    public static let maxCooldownRange = 10...300
    public static let penaltyStepRange = 1...30
}

public struct AdaptiveHintCooldownSnapshot: Codable, Equatable, Sendable {
    public let baseCooldownSeconds: Int
    public let maxCooldownSeconds: Int
    public let penaltyStepSeconds: Int
    public let consecutiveHintsUsed: Int
    public let lastHintUsedAt: Date?

    public init(
        baseCooldownSeconds: Int = 15,
        maxCooldownSeconds: Int = 120,
        penaltyStepSeconds: Int = 10,
        consecutiveHintsUsed: Int = 0,
        lastHintUsedAt: Date? = nil
    ) {
        self.baseCooldownSeconds = baseCooldownSeconds
        self.maxCooldownSeconds = max(baseCooldownSeconds, maxCooldownSeconds)
        self.penaltyStepSeconds = penaltyStepSeconds
        self.consecutiveHintsUsed = max(0, consecutiveHintsUsed)
        self.lastHintUsedAt = lastHintUsedAt
    }

    public var currentCooldownSeconds: Int {
        let (penalty, mulOverflow) = consecutiveHintsUsed.multipliedReportingOverflow(by: penaltyStepSeconds)
        if mulOverflow {
            return maxCooldownSeconds
        }
        let (total, addOverflow) = baseCooldownSeconds.addingReportingOverflow(penalty)
        if addOverflow {
            return maxCooldownSeconds
        }
        return min(maxCooldownSeconds, total)
    }

    public func remainingSeconds(at now: Date) -> Int {
        guard let lastHintUsedAt else {
            return 0
        }
        let elapsed = now.timeIntervalSince(lastHintUsedAt)
        if !elapsed.isFinite || elapsed <= 0 {
            return currentCooldownSeconds
        }
        let wholeElapsed = Int(min(elapsed, Double(Int.max / 2)).rounded(.towardZero))
        return max(0, currentCooldownSeconds - wholeElapsed)
    }

    public func isReady(at now: Date) -> Bool {
        remainingSeconds(at: now) == 0
    }
}

public enum AdaptiveHintCooldownError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidConfiguration
    case cooldownActive
    case overflow

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Hint cooldown settings could not be loaded."
        case .saveFailed:
            return "Hint cooldown settings could not be saved."
        case .invalidConfiguration:
            return "Hint cooldown durations are out of range."
        case .cooldownActive:
            return "Hint is still cooling down."
        case .overflow:
            return "Hint usage count exceeds the supported maximum."
        }
    }
}

public protocol AdaptiveHintCooldownStore: AnyObject {
    func load() throws -> AdaptiveHintCooldownSnapshot?
    func save(_ snapshot: AdaptiveHintCooldownSnapshot) throws
    func clear()
}

public final class InMemoryAdaptiveHintCooldownStore: AdaptiveHintCooldownStore {
    private var snapshot: AdaptiveHintCooldownSnapshot?

    public init(initialSnapshot: AdaptiveHintCooldownSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> AdaptiveHintCooldownSnapshot? {
        snapshot
    }

    public func save(_ snapshot: AdaptiveHintCooldownSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsAdaptiveHintCooldownStore: AdaptiveHintCooldownStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.adaptive_hint_cooldown.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> AdaptiveHintCooldownSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            let decoded = try decoder.decode(AdaptiveHintCooldownSnapshot.self, from: data)
            guard AdaptiveHintCooldownBounds.baseCooldownRange.contains(decoded.baseCooldownSeconds),
                  AdaptiveHintCooldownBounds.maxCooldownRange.contains(decoded.maxCooldownSeconds),
                  AdaptiveHintCooldownBounds.penaltyStepRange.contains(decoded.penaltyStepSeconds),
                  decoded.maxCooldownSeconds >= decoded.baseCooldownSeconds,
                  decoded.consecutiveHintsUsed >= 0 else {
                throw AdaptiveHintCooldownError.corruptedData
            }
            return decoded
        } catch let error as AdaptiveHintCooldownError {
            throw error
        } catch {
            throw AdaptiveHintCooldownError.corruptedData
        }
    }

    public func save(_ snapshot: AdaptiveHintCooldownSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw AdaptiveHintCooldownError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class AdaptiveHintCooldownController {
    private let store: AdaptiveHintCooldownStore
    public private(set) var snapshot: AdaptiveHintCooldownSnapshot
    public private(set) var lastError: AdaptiveHintCooldownError?

    public init(store: AdaptiveHintCooldownStore = InMemoryAdaptiveHintCooldownStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? AdaptiveHintCooldownSnapshot()
            self.lastError = nil
        } catch let error as AdaptiveHintCooldownError {
            self.snapshot = AdaptiveHintCooldownSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = AdaptiveHintCooldownSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func consumeHint(at now: Date = Date()) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isReady(at: now) else {
            lastError = .cooldownActive
            return false
        }
        let (nextCount, overflow) = snapshot.consecutiveHintsUsed.addingReportingOverflow(1)
        guard !overflow else {
            lastError = .overflow
            return false
        }
        return persist(AdaptiveHintCooldownSnapshot(
            baseCooldownSeconds: snapshot.baseCooldownSeconds,
            maxCooldownSeconds: snapshot.maxCooldownSeconds,
            penaltyStepSeconds: snapshot.penaltyStepSeconds,
            consecutiveHintsUsed: nextCount,
            lastHintUsedAt: now
        ))
    }

    @discardableResult
    public func recordIndependentMove() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.consecutiveHintsUsed > 0 else {
            return false
        }
        return persist(AdaptiveHintCooldownSnapshot(
            baseCooldownSeconds: snapshot.baseCooldownSeconds,
            maxCooldownSeconds: snapshot.maxCooldownSeconds,
            penaltyStepSeconds: snapshot.penaltyStepSeconds,
            consecutiveHintsUsed: snapshot.consecutiveHintsUsed - 1,
            lastHintUsedAt: snapshot.lastHintUsedAt
        ))
    }

    @discardableResult
    public func updateConfiguration(
        baseCooldownSeconds: Int,
        maxCooldownSeconds: Int,
        penaltyStepSeconds: Int
    ) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard AdaptiveHintCooldownBounds.baseCooldownRange.contains(baseCooldownSeconds),
              AdaptiveHintCooldownBounds.maxCooldownRange.contains(maxCooldownSeconds),
              AdaptiveHintCooldownBounds.penaltyStepRange.contains(penaltyStepSeconds),
              maxCooldownSeconds >= baseCooldownSeconds else {
            lastError = .invalidConfiguration
            return false
        }
        return persist(AdaptiveHintCooldownSnapshot(
            baseCooldownSeconds: baseCooldownSeconds,
            maxCooldownSeconds: maxCooldownSeconds,
            penaltyStepSeconds: penaltyStepSeconds,
            consecutiveHintsUsed: snapshot.consecutiveHintsUsed,
            lastHintUsedAt: snapshot.lastHintUsedAt
        ))
    }

    public func reset() {
        store.clear()
        snapshot = AdaptiveHintCooldownSnapshot()
        lastError = nil
    }

    private func persist(_ updated: AdaptiveHintCooldownSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard updated != snapshot else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as AdaptiveHintCooldownError {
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

public enum AdaptiveHintCooldownVisualState: String, Equatable, Sendable {
    case ready
    case coolingDown
}

@available(macOS 11.0, iOS 14.0, *)
public struct AdaptiveHintCooldownCardView: View {
    public let snapshot: AdaptiveHintCooldownSnapshot
    public let referenceDate: Date

    public init(snapshot: AdaptiveHintCooldownSnapshot, referenceDate: Date = Date()) {
        self.snapshot = snapshot
        self.referenceDate = referenceDate
    }

    public var remaining: Int {
        snapshot.remainingSeconds(at: referenceDate)
    }

    public var visualState: AdaptiveHintCooldownVisualState {
        remaining == 0 ? .ready : .coolingDown
    }

    public var accessibilitySummary: String {
        remaining == 0
            ? "Hint ready"
            : "Hint available in \(remaining) seconds"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Adaptive Hint Cooldown")
                .font(.headline)
            Text(remaining == 0 ? "Ready to use" : "Cooldown: \(remaining)s remaining")
                .font(.caption)
                .foregroundColor(.secondary)
            Text("Next cooldown: \(snapshot.currentCooldownSeconds)s · Streak: \(snapshot.consecutiveHintsUsed)")
                .font(.caption2)
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct AdaptiveHintCooldownErrorBannerView: View {
    public let error: AdaptiveHintCooldownError
    public let onReset: () -> Void

    public init(error: AdaptiveHintCooldownError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset hint cooldown")
        }
        .padding(10)
    }
}
#endif
