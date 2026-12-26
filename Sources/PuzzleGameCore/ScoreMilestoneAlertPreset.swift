import Foundation

public enum ScoreMilestoneAlertOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case banner
    case celebration

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .banner:
            return "Banner"
        case .celebration:
            return "Celebration"
        }
    }

    public var baseDurationSeconds: Double {
        switch self {
        case .off:
            return 0.0
        case .subtle:
            return 1.2
        case .banner:
            return 2.4
        case .celebration:
            return 3.6
        }
    }
}

public struct ScoreMilestoneAlertPresetSnapshot: Codable, Equatable, Sendable {
    public let style: ScoreMilestoneAlertOption
    public let respectDoNotDisturb: Bool
    public let boostHighContrast: Bool

    public init(
        style: ScoreMilestoneAlertOption = .banner,
        respectDoNotDisturb: Bool = true,
        boostHighContrast: Bool = true
    ) {
        self.style = style
        self.respectDoNotDisturb = respectDoNotDisturb
        self.boostHighContrast = boostHighContrast
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveDisplayDurationSeconds(
        isDoNotDisturb: Bool = false,
        isHighContrast: Bool = false
    ) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if respectDoNotDisturb && isDoNotDisturb {
            return 0.0
        }
        var duration = style.baseDurationSeconds
        if boostHighContrast && isHighContrast {
            duration *= 1.25
        }
        return duration
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var flags: [String] = []
        if respectDoNotDisturb {
            flags.append("dnd-safe")
        }
        if boostHighContrast {
            flags.append("high-contrast")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum ScoreMilestoneAlertPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Score milestone alert settings could not be loaded."
        case .saveFailed:
            return "Score milestone alert settings could not be saved."
        }
    }
}

public protocol ScoreMilestoneAlertPresetStore {
    func load() throws -> ScoreMilestoneAlertPresetSnapshot
    func save(_ snapshot: ScoreMilestoneAlertPresetSnapshot) throws
    func clear()
}

public final class InMemoryScoreMilestoneAlertPresetStore: ScoreMilestoneAlertPresetStore {
    private var snapshot: ScoreMilestoneAlertPresetSnapshot

    public init(initialSnapshot: ScoreMilestoneAlertPresetSnapshot = ScoreMilestoneAlertPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> ScoreMilestoneAlertPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: ScoreMilestoneAlertPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = ScoreMilestoneAlertPresetSnapshot()
    }
}

public final class UserDefaultsScoreMilestoneAlertPresetStore: ScoreMilestoneAlertPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.score_milestone_alert_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> ScoreMilestoneAlertPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return ScoreMilestoneAlertPresetSnapshot()
        }
        do {
            return try decoder.decode(ScoreMilestoneAlertPresetSnapshot.self, from: data)
        } catch {
            throw ScoreMilestoneAlertPresetError.corruptedData
        }
    }

    public func save(_ snapshot: ScoreMilestoneAlertPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw ScoreMilestoneAlertPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class ScoreMilestoneAlertPresetController {
    private let store: ScoreMilestoneAlertPresetStore
    public private(set) var snapshot: ScoreMilestoneAlertPresetSnapshot
    public private(set) var lastError: ScoreMilestoneAlertPresetError?

    public init(store: ScoreMilestoneAlertPresetStore = InMemoryScoreMilestoneAlertPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as ScoreMilestoneAlertPresetError {
            self.snapshot = ScoreMilestoneAlertPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = ScoreMilestoneAlertPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: ScoreMilestoneAlertOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(ScoreMilestoneAlertPresetSnapshot(
            style: style,
            respectDoNotDisturb: snapshot.respectDoNotDisturb,
            boostHighContrast: snapshot.boostHighContrast
        ))
    }

    @discardableResult
    public func setRespectDoNotDisturb(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.respectDoNotDisturb != enabled else {
            return false
        }
        return persist(ScoreMilestoneAlertPresetSnapshot(
            style: snapshot.style,
            respectDoNotDisturb: enabled,
            boostHighContrast: snapshot.boostHighContrast
        ))
    }

    @discardableResult
    public func setBoostHighContrast(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.boostHighContrast != enabled else {
            return false
        }
        return persist(ScoreMilestoneAlertPresetSnapshot(
            style: snapshot.style,
            respectDoNotDisturb: snapshot.respectDoNotDisturb,
            boostHighContrast: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = ScoreMilestoneAlertPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: ScoreMilestoneAlertPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as ScoreMilestoneAlertPresetError {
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
public enum ScoreMilestoneAlertPresetVisualState: Equatable, Sendable {
    case muted
    case compact
    case prominent
}

@available(macOS 11.0, iOS 14.0, *)
public struct ScoreMilestoneAlertPresetCardView: View {
    public let snapshot: ScoreMilestoneAlertPresetSnapshot
    public let onSelectStyle: ((ScoreMilestoneAlertOption) -> Void)?
    public let onToggleRespectDoNotDisturb: (() -> Void)?
    public let onToggleBoostHighContrast: (() -> Void)?

    public init(
        snapshot: ScoreMilestoneAlertPresetSnapshot,
        onSelectStyle: ((ScoreMilestoneAlertOption) -> Void)? = nil,
        onToggleRespectDoNotDisturb: (() -> Void)? = nil,
        onToggleBoostHighContrast: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleRespectDoNotDisturb = onToggleRespectDoNotDisturb
        self.onToggleBoostHighContrast = onToggleBoostHighContrast
    }

    public var visualState: ScoreMilestoneAlertPresetVisualState {
        switch snapshot.style {
        case .off:
            return .muted
        case .subtle:
            return .compact
        case .banner, .celebration:
            return .prominent
        }
    }

    public var dndSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "DND Safe: Disabled"
        }
        return snapshot.respectDoNotDisturb ? "DND Safe: On" : "DND Safe: Off"
    }

    public var highContrastButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Contrast: Disabled"
        }
        return snapshot.boostHighContrast ? "High Contrast: On" : "High Contrast: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Score milestone alert: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.respectDoNotDisturb {
            parts.append("Do Not Disturb respected")
        }
        if snapshot.boostHighContrast {
            parts.append("High contrast emphasis enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Score Milestone Alert")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(ScoreMilestoneAlertOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleRespectDoNotDisturb?() }) {
                    Text(dndSafeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleBoostHighContrast?() }) {
                    Text(highContrastButtonLabel)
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
public struct ScoreMilestoneAlertPresetErrorBannerView: View {
    public let error: ScoreMilestoneAlertPresetError
    public let onReset: (() -> Void)?

    public init(error: ScoreMilestoneAlertPresetError, onReset: (() -> Void)? = nil) {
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
