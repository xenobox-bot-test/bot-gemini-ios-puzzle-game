import Foundation

public enum ComboStreakTier: String, CaseIterable, Equatable, Codable, Sendable {
    case none
    case double
    case triple
    case superCombo
    case legendary

    public static func tier(for comboCount: Int) -> ComboStreakTier {
        switch comboCount {
        case ..<2:
            return .none
        case 2:
            return .double
        case 3:
            return .triple
        case 4...5:
            return .superCombo
        default:
            return .legendary
        }
    }

    public var displayTitle: String {
        switch self {
        case .none:
            return "No Combo"
        case .double:
            return "Double Combo"
        case .triple:
            return "Triple Combo"
        case .superCombo:
            return "Super Combo"
        case .legendary:
            return "Legendary Combo"
        }
    }
}

public struct ComboStreakSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var currentCombo: Int
    public private(set) var bestCombo: Int
    public private(set) var totalSuperOrHigherCount: Int

    public init(
        schemaVersion: Int = ComboStreakSnapshot.currentSchemaVersion,
        currentCombo: Int = 0,
        bestCombo: Int = 0,
        totalSuperOrHigherCount: Int = 0
    ) {
        let clampedCurrent = max(0, currentCombo)
        let clampedBest = max(clampedCurrent, max(0, bestCombo))
        self.schemaVersion = schemaVersion
        self.currentCombo = clampedCurrent
        self.bestCombo = clampedBest
        self.totalSuperOrHigherCount = max(0, totalSuperOrHigherCount)
    }

    public var activeTier: ComboStreakTier {
        ComboStreakTier.tier(for: currentCombo)
    }

    public var isHighlightVisible: Bool {
        currentCombo >= 2
    }

    public mutating func recordCombo(_ comboCount: Int) {
        let clamped = max(0, comboCount)
        currentCombo = clamped
        if clamped > bestCombo {
            bestCombo = clamped
        }
        let tier = ComboStreakTier.tier(for: clamped)
        if tier == .superCombo || tier == .legendary {
            totalSuperOrHigherCount += 1
        }
    }

    public mutating func clearCurrentCombo() {
        currentCombo = 0
    }
}

public enum ComboStreakError: Error, Equatable, Sendable {
    case invalidComboCount
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .invalidComboCount:
            return "Combo count cannot be negative."
        case .unsupportedSchemaVersion(let version):
            return "Saved combo streak uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved combo streak could not be read."
        }
    }
}

public protocol ComboStreakStore {
    func load() throws -> ComboStreakSnapshot?
    func save(_ snapshot: ComboStreakSnapshot) throws
    func clear()
}

public final class InMemoryComboStreakStore: ComboStreakStore {
    private var stored: ComboStreakSnapshot?

    public init(initialSnapshot: ComboStreakSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> ComboStreakSnapshot? {
        stored
    }

    public func save(_ snapshot: ComboStreakSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsComboStreakStore: ComboStreakStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.combo_streak.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> ComboStreakSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: ComboStreakSnapshot
        do {
            decoded = try decoder.decode(ComboStreakSnapshot.self, from: data)
        } catch {
            throw ComboStreakError.corruptedData
        }
        guard decoded.schemaVersion == ComboStreakSnapshot.currentSchemaVersion else {
            throw ComboStreakError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: ComboStreakSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class ComboStreakController {
    private let store: ComboStreakStore
    public private(set) var snapshot: ComboStreakSnapshot
    public private(set) var lastError: ComboStreakError?

    public init(store: ComboStreakStore = UserDefaultsComboStreakStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? ComboStreakSnapshot()
            self.lastError = nil
        } catch let error as ComboStreakError {
            self.snapshot = ComboStreakSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = ComboStreakSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordCombo(_ comboCount: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard comboCount >= 0 else {
            lastError = .invalidComboCount
            return false
        }
        var next = snapshot
        next.recordCombo(comboCount)
        guard next != snapshot else {
            return false
        }
        return persist(next)
    }

    public func clearCurrentCombo() {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.clearCurrentCombo()
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func clearError() {
        guard lastError != .corruptedData else {
            return
        }
        lastError = nil
    }

    public func reset() {
        store.clear()
        snapshot = ComboStreakSnapshot()
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: ComboStreakSnapshot) -> Bool {
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as ComboStreakError {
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
public struct ComboStreakBadgeView: View {
    public enum VisualState: Equatable {
        case idle
        case active
        case personalBest
    }

    public let snapshot: ComboStreakSnapshot

    public init(snapshot: ComboStreakSnapshot) {
        self.snapshot = snapshot
    }

    public var isPersonalBest: Bool {
        snapshot.currentCombo > 0 && snapshot.currentCombo >= snapshot.bestCombo
    }

    public var visualState: VisualState {
        guard snapshot.isHighlightVisible else {
            return .idle
        }
        return isPersonalBest ? .personalBest : .active
    }

    public var accentColor: Color {
        switch visualState {
        case .personalBest:
            return .yellow
        case .active:
            return .orange
        case .idle:
            return .secondary
        }
    }

    public var badgeText: String {
        snapshot.isHighlightVisible
            ? "\(snapshot.activeTier.displayTitle) x\(snapshot.currentCombo)"
            : "Best x\(snapshot.bestCombo)"
    }

    public var accessibilityLabel: String {
        if snapshot.isHighlightVisible {
            let suffix = isPersonalBest ? ", personal best" : ""
            return "Active combo streak: \(snapshot.activeTier.displayTitle) times \(snapshot.currentCombo)\(suffix)"
        }
        return "Best combo streak: times \(snapshot.bestCombo)"
    }

    public var accessibilityHint: String {
        switch visualState {
        case .personalBest:
            return "Personal best combo active. Keep merging tiles to set a new record"
        case .active:
            return "Keep merging tiles to extend your combo streak"
        case .idle:
            return "Merge tiles consecutively to start a combo streak"
        }
    }

    public var body: some View {
        HStack(spacing: 6) {
            Image(systemName: visualState == .personalBest ? "crown.fill" : (visualState == .active ? "flame.fill" : "sparkles"))
                .font(.caption.weight(.bold))
                .foregroundColor(accentColor)
                .accessibilityHidden(true)
            Text(badgeText)
                .font(.caption.weight(.bold))
                .foregroundColor(visualState == .idle ? .primary : accentColor)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(accentColor.opacity(0.14))
        .overlay(
            Capsule()
                .strokeBorder(
                    visualState == .personalBest ? accentColor.opacity(0.55) : Color.clear,
                    lineWidth: 1
                )
        )
        .clipShape(Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(accessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct ComboStreakErrorBannerView: View {
    public let error: ComboStreakError
    public let onReset: (() -> Void)?

    public init(error: ComboStreakError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Combo streak error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore combo streak tracking"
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
                    .accessibilityLabel("Reset combo streak")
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
