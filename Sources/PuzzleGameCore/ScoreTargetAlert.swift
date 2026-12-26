import Foundation

public struct ScoreTargetAlertSnapshot: Codable, Equatable, Sendable {
    public static let defaultTargetScore: Int = 1000
    public static let presetTargets: [Int] = [512, 1024, 2048]

    public let targetScore: Int
    public let reachedScore: Int?
    public let isAlertVisible: Bool

    public init(
        targetScore: Int = ScoreTargetAlertSnapshot.defaultTargetScore,
        reachedScore: Int? = nil,
        isAlertVisible: Bool = false
    ) {
        self.targetScore = targetScore > 0 ? targetScore : Self.defaultTargetScore
        self.reachedScore = reachedScore
        self.isAlertVisible = reachedScore != nil ? isAlertVisible : false
    }

    public var hasReachedTarget: Bool {
        reachedScore != nil
    }

    public func progressFraction(for currentScore: Int) -> Double {
        guard targetScore > 0 else { return 0 }
        let clamped = max(0, min(currentScore, targetScore))
        return Double(clamped) / Double(targetScore)
    }
}

public enum ScoreTargetAlertError: Error, Equatable, Sendable {
    case invalidTargetScore
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .invalidTargetScore:
            return "Score target must be greater than zero."
        case .corruptedData:
            return "Score target alert settings could not be loaded."
        case .saveFailed:
            return "Score target alert settings could not be saved."
        }
    }
}

public protocol ScoreTargetAlertStore {
    func load() throws -> ScoreTargetAlertSnapshot
    func save(_ snapshot: ScoreTargetAlertSnapshot) throws
    func clear()
}

public final class InMemoryScoreTargetAlertStore: ScoreTargetAlertStore {
    private var snapshot: ScoreTargetAlertSnapshot

    public init(initialSnapshot: ScoreTargetAlertSnapshot = ScoreTargetAlertSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> ScoreTargetAlertSnapshot {
        snapshot
    }

    public func save(_ snapshot: ScoreTargetAlertSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = ScoreTargetAlertSnapshot()
    }
}

public final class UserDefaultsScoreTargetAlertStore: ScoreTargetAlertStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let targetScore: Int
        let reachedScore: Int?
        let isAlertVisible: Bool?
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.score_target_alert.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> ScoreTargetAlertSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return ScoreTargetAlertSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard raw.targetScore > 0 else {
                throw ScoreTargetAlertError.corruptedData
            }
            if let reachedScore = raw.reachedScore, reachedScore < raw.targetScore {
                throw ScoreTargetAlertError.corruptedData
            }
            return ScoreTargetAlertSnapshot(
                targetScore: raw.targetScore,
                reachedScore: raw.reachedScore,
                isAlertVisible: raw.isAlertVisible ?? false
            )
        } catch let error as ScoreTargetAlertError {
            throw error
        } catch {
            throw ScoreTargetAlertError.corruptedData
        }
    }

    public func save(_ snapshot: ScoreTargetAlertSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw ScoreTargetAlertError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class ScoreTargetAlertController {
    private let store: ScoreTargetAlertStore
    public private(set) var snapshot: ScoreTargetAlertSnapshot
    public private(set) var lastError: ScoreTargetAlertError?

    public init(store: ScoreTargetAlertStore = InMemoryScoreTargetAlertStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as ScoreTargetAlertError {
            self.snapshot = ScoreTargetAlertSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = ScoreTargetAlertSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setTargetScore(_ newTarget: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard newTarget > 0 else {
            lastError = .invalidTargetScore
            return false
        }
        guard newTarget != snapshot.targetScore else {
            lastError = nil
            return false
        }
        let updated = ScoreTargetAlertSnapshot(
            targetScore: newTarget,
            reachedScore: nil,
            isAlertVisible: false
        )
        return persist(updated)
    }

    @discardableResult
    public func evaluateScore(_ currentScore: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard !snapshot.hasReachedTarget, currentScore >= snapshot.targetScore else {
            return false
        }
        let updated = ScoreTargetAlertSnapshot(
            targetScore: snapshot.targetScore,
            reachedScore: currentScore,
            isAlertVisible: true
        )
        return persist(updated)
    }

    @discardableResult
    public func dismissAlert() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isAlertVisible else {
            return false
        }
        let updated = ScoreTargetAlertSnapshot(
            targetScore: snapshot.targetScore,
            reachedScore: snapshot.reachedScore,
            isAlertVisible: false
        )
        return persist(updated)
    }

    @discardableResult
    public func resetForNewSession() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hasReachedTarget || snapshot.isAlertVisible else {
            return false
        }
        let updated = ScoreTargetAlertSnapshot(
            targetScore: snapshot.targetScore,
            reachedScore: nil,
            isAlertVisible: false
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = ScoreTargetAlertSnapshot()
        lastError = nil
    }

    private func persist(_ updated: ScoreTargetAlertSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as ScoreTargetAlertError {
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

public enum ScoreTargetAlertVisualState: String, Equatable, Sendable {
    case tracking
    case alertVisible
    case reachedDismissed
}

@available(macOS 11.0, iOS 14.0, *)
public struct ScoreTargetAlertCardView: View {
    public let snapshot: ScoreTargetAlertSnapshot
    public let currentScore: Int
    public let onDismiss: (() -> Void)?
    public let onSelectTarget: ((Int) -> Void)?

    public init(
        snapshot: ScoreTargetAlertSnapshot,
        currentScore: Int,
        onDismiss: (() -> Void)? = nil,
        onSelectTarget: ((Int) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.currentScore = currentScore
        self.onDismiss = onDismiss
        self.onSelectTarget = onSelectTarget
    }

    public var visualState: ScoreTargetAlertVisualState {
        if snapshot.isAlertVisible {
            return .alertVisible
        }
        return snapshot.hasReachedTarget ? .reachedDismissed : .tracking
    }

    public var accessibilitySummary: String {
        if let reachedScore = snapshot.reachedScore {
            return "Score target \(snapshot.targetScore) reached at \(reachedScore) points"
        }
        return "Score target \(snapshot.targetScore): \(max(0, currentScore)) points so far"
    }

    public var accessibilityHintText: String {
        if snapshot.isAlertVisible {
            return "Activate Dismiss to hide this target alert."
        }
        if snapshot.hasReachedTarget {
            return "Target reached for this session."
        }
        let remaining = max(0, snapshot.targetScore - max(0, currentScore))
        return "\(remaining) points remaining to reach your target."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: snapshot.hasReachedTarget ? "bell.badge.fill" : "bell")
                    .font(.caption)
                    .foregroundColor(snapshot.hasReachedTarget ? .green : .secondary)
                Text("Score Target")
                    .font(.caption.weight(.semibold))
                if snapshot.hasReachedTarget {
                    Text("Reached")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.green)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.14))
                        .clipShape(Capsule())
                }
                Spacer()
                Text("\(max(0, currentScore))/\(snapshot.targetScore)")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(snapshot.hasReachedTarget ? .green : .secondary)
            }
            ProgressView(value: snapshot.progressFraction(for: currentScore))
                .accentColor(snapshot.hasReachedTarget ? .green : .accentColor)
            if snapshot.isAlertVisible, let reachedScore = snapshot.reachedScore {
                HStack {
                    Text("Target reached at \(reachedScore) pts!")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.green)
                    Spacer()
                    if let onDismiss {
                        Button("Dismiss", action: onDismiss)
                            .font(.caption2.weight(.semibold))
                    }
                }
            }
            if let onSelectTarget {
                HStack(spacing: 6) {
                    ForEach(ScoreTargetAlertSnapshot.presetTargets, id: \.self) { preset in
                        Button("\(preset)") {
                            onSelectTarget(preset)
                        }
                        .font(.caption2.weight(snapshot.targetScore == preset ? .bold : .regular))
                        .foregroundColor(snapshot.targetScore == preset ? .white : .primary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(snapshot.targetScore == preset ? Color.accentColor : Color.secondary.opacity(0.14))
                        .clipShape(Capsule())
                    }
                    Spacer()
                }
            }
        }
        .padding(12)
        .background(snapshot.hasReachedTarget ? Color.green.opacity(0.08) : Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct ScoreTargetAlertErrorBannerView: View {
    public let error: ScoreTargetAlertError
    public let onReset: (() -> Void)?

    public init(error: ScoreTargetAlertError, onReset: (() -> Void)? = nil) {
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
        .accessibilityHint(Text("Activate Reset to clear corrupted score target alert data."))
    }
}
#endif
