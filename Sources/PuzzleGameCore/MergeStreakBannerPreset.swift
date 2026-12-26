import Foundation

public enum MergeStreakBannerOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case compact
    case expanded
    case glow

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .compact:
            return "Compact"
        case .expanded:
            return "Expanded"
        case .glow:
            return "Glow"
        }
    }

    public var minimumStreakThreshold: Int {
        switch self {
        case .off:
            return Int.max
        case .compact:
            return 2
        case .expanded:
            return 3
        case .glow:
            return 4
        }
    }
}

public struct MergeStreakBannerPresetSnapshot: Codable, Equatable, Sendable {
    public let style: MergeStreakBannerOption
    public let showMultiplierBadge: Bool
    public let keepVisibleDuringCombo: Bool

    public init(
        style: MergeStreakBannerOption = .compact,
        showMultiplierBadge: Bool = true,
        keepVisibleDuringCombo: Bool = true
    ) {
        self.style = style
        self.showMultiplierBadge = showMultiplierBadge
        self.keepVisibleDuringCombo = keepVisibleDuringCombo
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func shouldDisplay(forStreakCount streakCount: Int) -> Bool {
        guard isEnabled, streakCount > 0 else {
            return false
        }
        return streakCount >= style.minimumStreakThreshold
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var flags: [String] = []
        if showMultiplierBadge {
            flags.append("badge")
        }
        if keepVisibleDuringCombo {
            flags.append("sticky")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum MergeStreakBannerPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Merge streak banner settings could not be loaded."
        case .saveFailed:
            return "Merge streak banner settings could not be saved."
        }
    }
}

public protocol MergeStreakBannerPresetStore {
    func load() throws -> MergeStreakBannerPresetSnapshot
    func save(_ snapshot: MergeStreakBannerPresetSnapshot) throws
    func clear()
}

public final class InMemoryMergeStreakBannerPresetStore: MergeStreakBannerPresetStore {
    private var snapshot: MergeStreakBannerPresetSnapshot

    public init(initialSnapshot: MergeStreakBannerPresetSnapshot = MergeStreakBannerPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MergeStreakBannerPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: MergeStreakBannerPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MergeStreakBannerPresetSnapshot()
    }
}

public final class UserDefaultsMergeStreakBannerPresetStore: MergeStreakBannerPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.merge_streak_banner_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MergeStreakBannerPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MergeStreakBannerPresetSnapshot()
        }
        do {
            return try decoder.decode(MergeStreakBannerPresetSnapshot.self, from: data)
        } catch {
            throw MergeStreakBannerPresetError.corruptedData
        }
    }

    public func save(_ snapshot: MergeStreakBannerPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MergeStreakBannerPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MergeStreakBannerPresetController {
    private let store: MergeStreakBannerPresetStore
    public private(set) var snapshot: MergeStreakBannerPresetSnapshot
    public private(set) var lastError: MergeStreakBannerPresetError?

    public init(store: MergeStreakBannerPresetStore = InMemoryMergeStreakBannerPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MergeStreakBannerPresetError {
            self.snapshot = MergeStreakBannerPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MergeStreakBannerPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: MergeStreakBannerOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(MergeStreakBannerPresetSnapshot(
            style: style,
            showMultiplierBadge: snapshot.showMultiplierBadge,
            keepVisibleDuringCombo: snapshot.keepVisibleDuringCombo
        ))
    }

    @discardableResult
    public func setShowMultiplierBadge(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.showMultiplierBadge != enabled else {
            return false
        }
        return persist(MergeStreakBannerPresetSnapshot(
            style: snapshot.style,
            showMultiplierBadge: enabled,
            keepVisibleDuringCombo: snapshot.keepVisibleDuringCombo
        ))
    }

    @discardableResult
    public func setKeepVisibleDuringCombo(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.keepVisibleDuringCombo != enabled else {
            return false
        }
        return persist(MergeStreakBannerPresetSnapshot(
            style: snapshot.style,
            showMultiplierBadge: snapshot.showMultiplierBadge,
            keepVisibleDuringCombo: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = MergeStreakBannerPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: MergeStreakBannerPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MergeStreakBannerPresetError {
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
public enum MergeStreakBannerPresetVisualState: Equatable, Sendable {
    case hidden
    case sleek
    case dramatic
}

@available(macOS 11.0, iOS 14.0, *)
public struct MergeStreakBannerPresetCardView: View {
    public let snapshot: MergeStreakBannerPresetSnapshot
    public let onSelectStyle: ((MergeStreakBannerOption) -> Void)?
    public let onToggleShowMultiplierBadge: (() -> Void)?
    public let onToggleKeepVisibleDuringCombo: (() -> Void)?

    public init(
        snapshot: MergeStreakBannerPresetSnapshot,
        onSelectStyle: ((MergeStreakBannerOption) -> Void)? = nil,
        onToggleShowMultiplierBadge: (() -> Void)? = nil,
        onToggleKeepVisibleDuringCombo: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleShowMultiplierBadge = onToggleShowMultiplierBadge
        self.onToggleKeepVisibleDuringCombo = onToggleKeepVisibleDuringCombo
    }

    public var visualState: MergeStreakBannerPresetVisualState {
        switch snapshot.style {
        case .off:
            return .hidden
        case .compact:
            return .sleek
        case .expanded, .glow:
            return .dramatic
        }
    }

    public var badgeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Badge: Disabled"
        }
        return snapshot.showMultiplierBadge ? "Badge: On" : "Badge: Off"
    }

    public var stickyButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Sticky: Disabled"
        }
        return snapshot.keepVisibleDuringCombo ? "Sticky: On" : "Sticky: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Merge streak banner: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.showMultiplierBadge {
            parts.append("Multiplier badge enabled")
        }
        if snapshot.keepVisibleDuringCombo {
            parts.append("Sticky during combo enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Merge Streak Banner")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(MergeStreakBannerOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleShowMultiplierBadge?() }) {
                    Text(badgeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleKeepVisibleDuringCombo?() }) {
                    Text(stickyButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MergeStreakBannerPresetErrorBannerView: View {
    public let error: MergeStreakBannerPresetError
    public let onReset: (() -> Void)?

    public init(error: MergeStreakBannerPresetError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption)
            }
        }
        .padding(8)
    }
}
#endif
