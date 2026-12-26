import Foundation

public enum CornerBadgeVariant: String, Codable, Equatable, Sendable, CaseIterable {
    case hidden
    case minimal
    case pill
    case ribbon

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .minimal:
            return "Minimal"
        case .pill:
            return "Pill"
        case .ribbon:
            return "Ribbon"
        }
    }

    public var cornerRadiusPoints: Double {
        switch self {
        case .hidden:
            return 0.0
        case .minimal:
            return 4.0
        case .pill:
            return 12.0
        case .ribbon:
            return 2.0
        }
    }
}

public struct CornerBadgeStyleSnapshot: Codable, Equatable, Sendable {
    public let variant: CornerBadgeVariant
    public let showMultiplierText: Bool
    public let pulseOnNewBest: Bool

    public init(
        variant: CornerBadgeVariant = .pill,
        showMultiplierText: Bool = true,
        pulseOnNewBest: Bool = false
    ) {
        self.variant = variant
        self.showMultiplierText = showMultiplierText
        self.pulseOnNewBest = pulseOnNewBest
    }

    public var isVisible: Bool {
        variant != .hidden
    }

    public var statusLabel: String {
        guard isVisible else {
            return "Hidden"
        }
        var modifiers: [String] = []
        if showMultiplierText {
            modifiers.append("multiplier")
        }
        if pulseOnNewBest {
            modifiers.append("pulse")
        }
        guard !modifiers.isEmpty else {
            return variant.displayName
        }
        return "\(variant.displayName) (\(modifiers.joined(separator: ", ")))"
    }
}

public enum CornerBadgeStyleError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Corner badge style settings could not be loaded."
        case .saveFailed:
            return "Corner badge style settings could not be saved."
        }
    }
}

public protocol CornerBadgeStyleStore {
    func load() throws -> CornerBadgeStyleSnapshot
    func save(_ snapshot: CornerBadgeStyleSnapshot) throws
    func clear()
}

public final class InMemoryCornerBadgeStyleStore: CornerBadgeStyleStore {
    private var snapshot: CornerBadgeStyleSnapshot

    public init(initialSnapshot: CornerBadgeStyleSnapshot = CornerBadgeStyleSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> CornerBadgeStyleSnapshot {
        snapshot
    }

    public func save(_ snapshot: CornerBadgeStyleSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = CornerBadgeStyleSnapshot()
    }
}

public final class UserDefaultsCornerBadgeStyleStore: CornerBadgeStyleStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.corner_badge_style.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> CornerBadgeStyleSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return CornerBadgeStyleSnapshot()
        }
        do {
            return try decoder.decode(CornerBadgeStyleSnapshot.self, from: data)
        } catch {
            throw CornerBadgeStyleError.corruptedData
        }
    }

    public func save(_ snapshot: CornerBadgeStyleSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw CornerBadgeStyleError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class CornerBadgeStyleController {
    private let store: CornerBadgeStyleStore
    public private(set) var snapshot: CornerBadgeStyleSnapshot
    public private(set) var lastError: CornerBadgeStyleError?

    public init(store: CornerBadgeStyleStore = InMemoryCornerBadgeStyleStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as CornerBadgeStyleError {
            self.snapshot = CornerBadgeStyleSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = CornerBadgeStyleSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectVariant(_ variant: CornerBadgeVariant) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.variant != variant else {
            return false
        }
        return persist(CornerBadgeStyleSnapshot(
            variant: variant,
            showMultiplierText: snapshot.showMultiplierText,
            pulseOnNewBest: snapshot.pulseOnNewBest
        ))
    }

    @discardableResult
    public func setShowMultiplierText(_ show: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.showMultiplierText != show else {
            return false
        }
        return persist(CornerBadgeStyleSnapshot(
            variant: snapshot.variant,
            showMultiplierText: show,
            pulseOnNewBest: snapshot.pulseOnNewBest
        ))
    }

    @discardableResult
    public func setPulseOnNewBest(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.pulseOnNewBest != enabled else {
            return false
        }
        return persist(CornerBadgeStyleSnapshot(
            variant: snapshot.variant,
            showMultiplierText: snapshot.showMultiplierText,
            pulseOnNewBest: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = CornerBadgeStyleSnapshot()
        lastError = nil
    }

    private func persist(_ updated: CornerBadgeStyleSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as CornerBadgeStyleError {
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
public enum CornerBadgeStyleVisualState: Equatable, Sendable {
    case hidden
    case standard
    case animated
}

@available(macOS 11.0, iOS 14.0, *)
public struct CornerBadgeStyleCardView: View {
    public let snapshot: CornerBadgeStyleSnapshot
    public let onSelectVariant: ((CornerBadgeVariant) -> Void)?
    public let onToggleMultiplierText: (() -> Void)?
    public let onTogglePulseOnNewBest: (() -> Void)?

    public init(
        snapshot: CornerBadgeStyleSnapshot,
        onSelectVariant: ((CornerBadgeVariant) -> Void)? = nil,
        onToggleMultiplierText: (() -> Void)? = nil,
        onTogglePulseOnNewBest: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectVariant = onSelectVariant
        self.onToggleMultiplierText = onToggleMultiplierText
        self.onTogglePulseOnNewBest = onTogglePulseOnNewBest
    }

    public var visualState: CornerBadgeStyleVisualState {
        guard snapshot.isVisible else {
            return .hidden
        }
        return snapshot.pulseOnNewBest ? .animated : .standard
    }

    public var accessibilitySummary: String {
        var parts = ["Corner badge style: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.showMultiplierText {
            parts.append("Multiplier text visible")
        }
        if snapshot.pulseOnNewBest {
            parts.append("Pulse on new best enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Corner Badge Style")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(CornerBadgeVariant.allCases, id: \.self) { variant in
                    Button(action: { onSelectVariant?(variant) }) {
                        Text(variant.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleMultiplierText?() }) {
                    Text(snapshot.showMultiplierText ? "Multiplier: On" : "Multiplier: Off")
                        .font(.caption)
                }
                Button(action: { onTogglePulseOnNewBest?() }) {
                    Text(snapshot.pulseOnNewBest ? "Pulse: On" : "Pulse: Off")
                        .font(.caption)
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct CornerBadgeStyleErrorBannerView: View {
    public let error: CornerBadgeStyleError
    public let onReset: (() -> Void)?

    public init(error: CornerBadgeStyleError, onReset: (() -> Void)? = nil) {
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
