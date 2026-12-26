import Foundation

public struct QuickRestartGuardSnapshot: Codable, Equatable, Sendable {
    public static let defaultMinimumScore: Int = 256
    public static let supportedMinimumScores: [Int] = [0, 128, 256, 512, 1024]

    public let isEnabled: Bool
    public let minimumScoreThreshold: Int
    public let preventedRestartsCount: Int

    public init(
        isEnabled: Bool = true,
        minimumScoreThreshold: Int = Self.defaultMinimumScore,
        preventedRestartsCount: Int = 0
    ) {
        self.isEnabled = isEnabled
        self.minimumScoreThreshold = Self.supportedMinimumScores.contains(minimumScoreThreshold)
            ? minimumScoreThreshold
            : Self.defaultMinimumScore
        self.preventedRestartsCount = max(0, preventedRestartsCount)
    }

    public func shouldConfirmRestart(currentScore: Int) -> Bool {
        isEnabled && currentScore >= minimumScoreThreshold
    }

    public var statusLabel: String {
        isEnabled ? "Guard at \(minimumScoreThreshold)+ pts" : "Restart guard off"
    }
}

public enum QuickRestartGuardError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Quick restart guard data could not be loaded."
        case .saveFailed:
            return "Quick restart guard data could not be saved."
        }
    }
}

public protocol QuickRestartGuardStore {
    func load() throws -> QuickRestartGuardSnapshot
    func save(_ snapshot: QuickRestartGuardSnapshot) throws
    func clear()
}

public final class InMemoryQuickRestartGuardStore: QuickRestartGuardStore {
    private var snapshot: QuickRestartGuardSnapshot

    public init(initialSnapshot: QuickRestartGuardSnapshot = QuickRestartGuardSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> QuickRestartGuardSnapshot {
        snapshot
    }

    public func save(_ snapshot: QuickRestartGuardSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = QuickRestartGuardSnapshot()
    }
}

public final class UserDefaultsQuickRestartGuardStore: QuickRestartGuardStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let isEnabled: Bool
        let minimumScoreThreshold: Int
        let preventedRestartsCount: Int
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.quick_restart_guard.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> QuickRestartGuardSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return QuickRestartGuardSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard QuickRestartGuardSnapshot.supportedMinimumScores.contains(raw.minimumScoreThreshold),
                  raw.preventedRestartsCount >= 0 else {
                throw QuickRestartGuardError.corruptedData
            }
            return QuickRestartGuardSnapshot(
                isEnabled: raw.isEnabled,
                minimumScoreThreshold: raw.minimumScoreThreshold,
                preventedRestartsCount: raw.preventedRestartsCount
            )
        } catch let error as QuickRestartGuardError {
            throw error
        } catch {
            throw QuickRestartGuardError.corruptedData
        }
    }

    public func save(_ snapshot: QuickRestartGuardSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw QuickRestartGuardError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class QuickRestartGuardController {
    private let store: QuickRestartGuardStore
    public private(set) var snapshot: QuickRestartGuardSnapshot
    public private(set) var lastError: QuickRestartGuardError?

    public init(store: QuickRestartGuardStore = InMemoryQuickRestartGuardStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as QuickRestartGuardError {
            self.snapshot = QuickRestartGuardSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = QuickRestartGuardSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ isEnabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled != isEnabled else {
            return false
        }
        return persist(QuickRestartGuardSnapshot(
            isEnabled: isEnabled,
            minimumScoreThreshold: snapshot.minimumScoreThreshold,
            preventedRestartsCount: snapshot.preventedRestartsCount
        ))
    }

    @discardableResult
    public func setMinimumScoreThreshold(_ threshold: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard QuickRestartGuardSnapshot.supportedMinimumScores.contains(threshold),
              snapshot.minimumScoreThreshold != threshold else {
            return false
        }
        return persist(QuickRestartGuardSnapshot(
            isEnabled: snapshot.isEnabled,
            minimumScoreThreshold: threshold,
            preventedRestartsCount: snapshot.preventedRestartsCount
        ))
    }

    @discardableResult
    public func recordPreventedRestart() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        return persist(QuickRestartGuardSnapshot(
            isEnabled: true,
            minimumScoreThreshold: snapshot.minimumScoreThreshold,
            preventedRestartsCount: snapshot.preventedRestartsCount + 1
        ))
    }

    public func reset() {
        store.clear()
        snapshot = QuickRestartGuardSnapshot()
        lastError = nil
    }

    private func persist(_ updated: QuickRestartGuardSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as QuickRestartGuardError {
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

public enum QuickRestartGuardVisualState: String, Equatable, Sendable {
    case active
    case disabled
}

@available(macOS 11.0, iOS 14.0, *)
public struct QuickRestartGuardCardView: View {
    public let snapshot: QuickRestartGuardSnapshot
    public let onToggleEnabled: (() -> Void)?
    public let onSelectThreshold: ((Int) -> Void)?

    public init(
        snapshot: QuickRestartGuardSnapshot,
        onToggleEnabled: (() -> Void)? = nil,
        onSelectThreshold: ((Int) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onToggleEnabled = onToggleEnabled
        self.onSelectThreshold = onSelectThreshold
    }

    public var visualState: QuickRestartGuardVisualState {
        snapshot.isEnabled ? .active : .disabled
    }

    public var accessibilitySummary: String {
        if snapshot.isEnabled {
            return "Quick restart guard active at \(snapshot.minimumScoreThreshold) points. Prevented \(snapshot.preventedRestartsCount) accidental restarts."
        }
        return "Quick restart guard is turned off."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.isEnabled ? "shield.lefthalf.fill" : "shield.slash")
                    .foregroundColor(snapshot.isEnabled ? .green : .secondary)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onToggleEnabled {
                    Button(snapshot.isEnabled ? "Off" : "On", action: onToggleEnabled)
                        .font(.caption2.weight(.semibold))
                }
            }
            if snapshot.isEnabled, let onSelectThreshold {
                HStack(spacing: 6) {
                    ForEach(QuickRestartGuardSnapshot.supportedMinimumScores, id: \.self) { threshold in
                        Button("\(threshold)+") {
                            onSelectThreshold(threshold)
                        }
                        .font(.caption2.monospacedDigit().weight(snapshot.minimumScoreThreshold == threshold ? .bold : .regular))
                    }
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct QuickRestartGuardErrorBannerView: View {
    public let error: QuickRestartGuardError
    public let onReset: (() -> Void)?

    public init(error: QuickRestartGuardError, onReset: (() -> Void)? = nil) {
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
