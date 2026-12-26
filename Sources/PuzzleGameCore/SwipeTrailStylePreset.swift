import Foundation

public enum SwipeTrailStyleOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case ribbon
    case spark

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .ribbon:
            return "Ribbon"
        case .spark:
            return "Spark"
        }
    }

    public var baseWidthPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .subtle:
            return 3.0
        case .ribbon:
            return 8.0
        case .spark:
            return 6.0
        }
    }
}

public struct SwipeTrailStylePresetSnapshot: Codable, Equatable, Sendable {
    public let style: SwipeTrailStyleOption
    public let scaleWithVelocity: Bool
    public let fadeOnRelease: Bool

    public init(
        style: SwipeTrailStyleOption = .subtle,
        scaleWithVelocity: Bool = true,
        fadeOnRelease: Bool = true
    ) {
        self.style = style
        self.scaleWithVelocity = scaleWithVelocity
        self.fadeOnRelease = fadeOnRelease
    }

    public var isVisible: Bool {
        style != .off
    }

    public func effectiveTrailWidthPoints(forVelocityPointsPerSecond velocity: Double) -> Double {
        guard isVisible, velocity.isFinite, velocity >= 0.0 else {
            return 0.0
        }
        guard scaleWithVelocity else {
            return style.baseWidthPoints
        }
        let clampedFactor = min(max(velocity / 600.0, 0.5), 1.8)
        return style.baseWidthPoints * clampedFactor
    }

    public var statusLabel: String {
        guard isVisible else {
            return "Off"
        }
        var flags: [String] = []
        if scaleWithVelocity {
            flags.append("velocity")
        }
        if fadeOnRelease {
            flags.append("fade")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum SwipeTrailStylePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Swipe trail style settings could not be loaded."
        case .saveFailed:
            return "Swipe trail style settings could not be saved."
        }
    }
}

public protocol SwipeTrailStylePresetStore {
    func load() throws -> SwipeTrailStylePresetSnapshot
    func save(_ snapshot: SwipeTrailStylePresetSnapshot) throws
    func clear()
}

public final class InMemorySwipeTrailStylePresetStore: SwipeTrailStylePresetStore {
    private var snapshot: SwipeTrailStylePresetSnapshot

    public init(initialSnapshot: SwipeTrailStylePresetSnapshot = SwipeTrailStylePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> SwipeTrailStylePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: SwipeTrailStylePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = SwipeTrailStylePresetSnapshot()
    }
}

public final class UserDefaultsSwipeTrailStylePresetStore: SwipeTrailStylePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.swipe_trail_style_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SwipeTrailStylePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return SwipeTrailStylePresetSnapshot()
        }
        do {
            return try decoder.decode(SwipeTrailStylePresetSnapshot.self, from: data)
        } catch {
            throw SwipeTrailStylePresetError.corruptedData
        }
    }

    public func save(_ snapshot: SwipeTrailStylePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SwipeTrailStylePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SwipeTrailStylePresetController {
    private let store: SwipeTrailStylePresetStore
    public private(set) var snapshot: SwipeTrailStylePresetSnapshot
    public private(set) var lastError: SwipeTrailStylePresetError?

    public init(store: SwipeTrailStylePresetStore = InMemorySwipeTrailStylePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as SwipeTrailStylePresetError {
            self.snapshot = SwipeTrailStylePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SwipeTrailStylePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: SwipeTrailStyleOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(SwipeTrailStylePresetSnapshot(
            style: style,
            scaleWithVelocity: snapshot.scaleWithVelocity,
            fadeOnRelease: snapshot.fadeOnRelease
        ))
    }

    @discardableResult
    public func setScaleWithVelocity(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.scaleWithVelocity != enabled else {
            return false
        }
        return persist(SwipeTrailStylePresetSnapshot(
            style: snapshot.style,
            scaleWithVelocity: enabled,
            fadeOnRelease: snapshot.fadeOnRelease
        ))
    }

    @discardableResult
    public func setFadeOnRelease(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.fadeOnRelease != enabled else {
            return false
        }
        return persist(SwipeTrailStylePresetSnapshot(
            style: snapshot.style,
            scaleWithVelocity: snapshot.scaleWithVelocity,
            fadeOnRelease: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = SwipeTrailStylePresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: SwipeTrailStylePresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as SwipeTrailStylePresetError {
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
public enum SwipeTrailStylePresetVisualState: Equatable, Sendable {
    case hidden
    case sleek
    case expressive
}

@available(macOS 11.0, iOS 14.0, *)
public struct SwipeTrailStylePresetCardView: View {
    public let snapshot: SwipeTrailStylePresetSnapshot
    public let onSelectStyle: ((SwipeTrailStyleOption) -> Void)?
    public let onToggleScaleWithVelocity: (() -> Void)?
    public let onToggleFadeOnRelease: (() -> Void)?

    public init(
        snapshot: SwipeTrailStylePresetSnapshot,
        onSelectStyle: ((SwipeTrailStyleOption) -> Void)? = nil,
        onToggleScaleWithVelocity: (() -> Void)? = nil,
        onToggleFadeOnRelease: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleScaleWithVelocity = onToggleScaleWithVelocity
        self.onToggleFadeOnRelease = onToggleFadeOnRelease
    }

    public var visualState: SwipeTrailStylePresetVisualState {
        switch snapshot.style {
        case .off:
            return .hidden
        case .subtle:
            return .sleek
        case .ribbon, .spark:
            return .expressive
        }
    }

    public var velocityButtonLabel: String {
        guard snapshot.isVisible else {
            return "Velocity: Disabled"
        }
        return snapshot.scaleWithVelocity ? "Velocity: On" : "Velocity: Off"
    }

    public var fadeButtonLabel: String {
        guard snapshot.isVisible else {
            return "Fade: Disabled"
        }
        return snapshot.fadeOnRelease ? "Fade: On" : "Fade: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Swipe trail style: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.scaleWithVelocity {
            parts.append("Velocity width scaling enabled")
        }
        if snapshot.fadeOnRelease {
            parts.append("Fade on release enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Swipe Trail")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(SwipeTrailStyleOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleScaleWithVelocity?() }) {
                    Text(velocityButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleFadeOnRelease?() }) {
                    Text(fadeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct SwipeTrailStylePresetErrorBannerView: View {
    public let error: SwipeTrailStylePresetError
    public let onReset: (() -> Void)?

    public init(error: SwipeTrailStylePresetError, onReset: (() -> Void)? = nil) {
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
