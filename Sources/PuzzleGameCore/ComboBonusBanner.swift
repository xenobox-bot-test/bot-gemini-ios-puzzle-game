import Foundation

public struct ComboBonusBannerSnapshot: Codable, Equatable, Sendable {
    public static let minimumComboForBanner: Int = 2

    public let activeComboCount: Int
    public let bestComboCount: Int
    public let bonusPoints: Int
    public let isBannerVisible: Bool

    public init(
        activeComboCount: Int = 0,
        bestComboCount: Int = 0,
        bonusPoints: Int = 0,
        isBannerVisible: Bool = false
    ) {
        let safeActive = max(0, activeComboCount)
        let safeBest = max(safeActive, bestComboCount)
        let safeBonus = max(0, bonusPoints)
        self.activeComboCount = safeActive
        self.bestComboCount = safeBest
        self.bonusPoints = safeBonus
        self.isBannerVisible = safeActive >= Self.minimumComboForBanner ? isBannerVisible : false
    }

    public var hasActiveBanner: Bool {
        isBannerVisible && activeComboCount >= Self.minimumComboForBanner
    }

    public var label: String {
        if hasActiveBanner {
            return "Combo x\(activeComboCount)"
        }
        return "No active combo"
    }
}

public enum ComboBonusBannerError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Combo bonus banner data could not be loaded."
        case .saveFailed:
            return "Combo bonus banner data could not be saved."
        }
    }
}

public protocol ComboBonusBannerStore {
    func load() throws -> ComboBonusBannerSnapshot
    func save(_ snapshot: ComboBonusBannerSnapshot) throws
    func clear()
}

public final class InMemoryComboBonusBannerStore: ComboBonusBannerStore {
    private var snapshot: ComboBonusBannerSnapshot

    public init(initialSnapshot: ComboBonusBannerSnapshot = ComboBonusBannerSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> ComboBonusBannerSnapshot {
        snapshot
    }

    public func save(_ snapshot: ComboBonusBannerSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = ComboBonusBannerSnapshot()
    }
}

public final class UserDefaultsComboBonusBannerStore: ComboBonusBannerStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let activeComboCount: Int
        let bestComboCount: Int
        let bonusPoints: Int
        let isBannerVisible: Bool?
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.combo_bonus_banner.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> ComboBonusBannerSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return ComboBonusBannerSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard raw.activeComboCount >= 0,
                  raw.bestComboCount >= raw.activeComboCount,
                  raw.bonusPoints >= 0 else {
                throw ComboBonusBannerError.corruptedData
            }
            return ComboBonusBannerSnapshot(
                activeComboCount: raw.activeComboCount,
                bestComboCount: raw.bestComboCount,
                bonusPoints: raw.bonusPoints,
                isBannerVisible: raw.isBannerVisible ?? false
            )
        } catch let error as ComboBonusBannerError {
            throw error
        } catch {
            throw ComboBonusBannerError.corruptedData
        }
    }

    public func save(_ snapshot: ComboBonusBannerSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw ComboBonusBannerError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class ComboBonusBannerController {
    private let store: ComboBonusBannerStore
    public private(set) var snapshot: ComboBonusBannerSnapshot
    public private(set) var lastError: ComboBonusBannerError?

    public init(store: ComboBonusBannerStore = InMemoryComboBonusBannerStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as ComboBonusBannerError {
            self.snapshot = ComboBonusBannerSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = ComboBonusBannerSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordCombo(count: Int, bonusPoints: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard count >= 0, bonusPoints >= 0 else {
            return false
        }
        let bestCombo = max(snapshot.bestComboCount, count)
        let shouldShow = count >= ComboBonusBannerSnapshot.minimumComboForBanner
        let updated = ComboBonusBannerSnapshot(
            activeComboCount: count,
            bestComboCount: bestCombo,
            bonusPoints: shouldShow ? bonusPoints : 0,
            isBannerVisible: shouldShow
        )
        guard updated != snapshot else {
            return false
        }
        return persist(updated)
    }

    @discardableResult
    public func dismissBanner() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isBannerVisible else {
            return false
        }
        let updated = ComboBonusBannerSnapshot(
            activeComboCount: snapshot.activeComboCount,
            bestComboCount: snapshot.bestComboCount,
            bonusPoints: snapshot.bonusPoints,
            isBannerVisible: false
        )
        return persist(updated)
    }

    @discardableResult
    public func clearActiveCombo() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.activeComboCount > 0 || snapshot.bonusPoints > 0 || snapshot.isBannerVisible else {
            return false
        }
        let updated = ComboBonusBannerSnapshot(
            activeComboCount: 0,
            bestComboCount: snapshot.bestComboCount,
            bonusPoints: 0,
            isBannerVisible: false
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = ComboBonusBannerSnapshot()
        lastError = nil
    }

    private func persist(_ updated: ComboBonusBannerSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as ComboBonusBannerError {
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

public enum ComboBonusBannerVisualState: String, Equatable, Sendable {
    case hidden
    case active
    case bestOnly
}

@available(macOS 11.0, iOS 14.0, *)
public struct ComboBonusBannerCardView: View {
    public let snapshot: ComboBonusBannerSnapshot
    public let onDismiss: (() -> Void)?

    public init(
        snapshot: ComboBonusBannerSnapshot,
        onDismiss: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onDismiss = onDismiss
    }

    public var visualState: ComboBonusBannerVisualState {
        if snapshot.hasActiveBanner {
            return .active
        }
        return snapshot.bestComboCount >= ComboBonusBannerSnapshot.minimumComboForBanner ? .bestOnly : .hidden
    }

    public var accessibilitySummary: String {
        if snapshot.hasActiveBanner {
            return "Combo times \(snapshot.activeComboCount), plus \(snapshot.bonusPoints) bonus points"
        }
        if snapshot.bestComboCount >= ComboBonusBannerSnapshot.minimumComboForBanner {
            return "Best combo times \(snapshot.bestComboCount)"
        }
        return "No combo bonus yet"
    }

    public var accessibilityHintText: String {
        if snapshot.hasActiveBanner {
            return "Activate Dismiss to hide this combo bonus banner."
        }
        return "Chain consecutive merges to earn combo bonus points."
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: snapshot.hasActiveBanner ? "flame.fill" : "flame")
                .foregroundColor(snapshot.hasActiveBanner ? .orange : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(snapshot.label)
                    .font(.caption.weight(.semibold))
                if snapshot.hasActiveBanner {
                    Text("+\(snapshot.bonusPoints) bonus pts")
                        .font(.caption2.monospacedDigit())
                        .foregroundColor(.orange)
                } else if snapshot.bestComboCount >= ComboBonusBannerSnapshot.minimumComboForBanner {
                    Text("Best: x\(snapshot.bestComboCount)")
                        .font(.caption2.monospacedDigit())
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            if snapshot.hasActiveBanner, let onDismiss {
                Button("Dismiss", action: onDismiss)
                    .font(.caption2.weight(.semibold))
            }
        }
        .padding(10)
        .background(snapshot.hasActiveBanner ? Color.orange.opacity(0.12) : Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct ComboBonusBannerErrorBannerView: View {
    public let error: ComboBonusBannerError
    public let onReset: (() -> Void)?

    public init(error: ComboBonusBannerError, onReset: (() -> Void)? = nil) {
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
        .accessibilityHint(Text("Activate Reset to clear corrupted combo bonus banner data."))
    }
}
#endif
