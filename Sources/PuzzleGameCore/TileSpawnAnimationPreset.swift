import Foundation

public enum TileSpawnAnimationStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case pop
    case fade
    case slideUp

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .pop:
            return "Pop"
        case .fade:
            return "Fade"
        case .slideUp:
            return "Slide Up"
        }
    }

    public var initialScale: Double {
        switch self {
        case .none:
            return 1.0
        case .pop:
            return 0.65
        case .fade:
            return 0.96
        case .slideUp:
            return 0.90
        }
    }

    public var defaultDurationMilliseconds: Int {
        switch self {
        case .none:
            return 0
        case .pop:
            return 140
        case .fade:
            return 220
        case .slideUp:
            return 140
        }
    }
}

public struct TileSpawnAnimationPresetSnapshot: Codable, Equatable, Sendable {
    public static let allowedDurationsMilliseconds: [Int] = [0, 80, 140, 220, 320]
    public static let defaultStyle: TileSpawnAnimationStyle = .pop
    public static let defaultDurationMilliseconds: Int = 140

    public let style: TileSpawnAnimationStyle
    public let durationMilliseconds: Int
    public let reduceMotionOverride: Bool

    public init(
        style: TileSpawnAnimationStyle = defaultStyle,
        durationMilliseconds: Int = defaultDurationMilliseconds,
        reduceMotionOverride: Bool = false
    ) {
        self.style = style
        if Self.allowedDurationsMilliseconds.contains(durationMilliseconds) {
            self.durationMilliseconds = durationMilliseconds
        } else {
            self.durationMilliseconds = style.defaultDurationMilliseconds
        }
        self.reduceMotionOverride = reduceMotionOverride
    }

    public var effectiveStyle: TileSpawnAnimationStyle {
        reduceMotionOverride ? .none : style
    }

    public var effectiveDurationMilliseconds: Int {
        (reduceMotionOverride || style == .none) ? 0 : durationMilliseconds
    }

    public var statusLabel: String {
        if style == .none {
            return "None (0ms)"
        }
        if reduceMotionOverride {
            return "\(style.displayName) (reduced motion)"
        }
        if durationMilliseconds == 0 {
            return "None (0ms)"
        }
        return "\(style.displayName) (\(durationMilliseconds)ms)"
    }
}

public enum TileSpawnAnimationPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile spawn animation preset data could not be loaded."
        case .saveFailed:
            return "Tile spawn animation preset data could not be saved."
        }
    }
}

public protocol TileSpawnAnimationPresetStore {
    func load() throws -> TileSpawnAnimationPresetSnapshot
    func save(_ snapshot: TileSpawnAnimationPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileSpawnAnimationPresetStore: TileSpawnAnimationPresetStore {
    private var snapshot: TileSpawnAnimationPresetSnapshot

    public init(initialSnapshot: TileSpawnAnimationPresetSnapshot = TileSpawnAnimationPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileSpawnAnimationPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileSpawnAnimationPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileSpawnAnimationPresetSnapshot()
    }
}

public final class UserDefaultsTileSpawnAnimationPresetStore: TileSpawnAnimationPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_spawn_animation_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileSpawnAnimationPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileSpawnAnimationPresetSnapshot()
        }
        let decoded: TileSpawnAnimationPresetSnapshot
        do {
            decoded = try decoder.decode(TileSpawnAnimationPresetSnapshot.self, from: data)
        } catch {
            throw TileSpawnAnimationPresetError.corruptedData
        }
        guard let rawObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawDuration = rawObject["durationMilliseconds"] as? Int,
              TileSpawnAnimationPresetSnapshot.allowedDurationsMilliseconds.contains(rawDuration) else {
            throw TileSpawnAnimationPresetError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: TileSpawnAnimationPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileSpawnAnimationPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileSpawnAnimationPresetController {
    private let store: TileSpawnAnimationPresetStore
    public private(set) var snapshot: TileSpawnAnimationPresetSnapshot
    public private(set) var lastError: TileSpawnAnimationPresetError?

    public init(store: TileSpawnAnimationPresetStore = InMemoryTileSpawnAnimationPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileSpawnAnimationPresetError {
            self.snapshot = TileSpawnAnimationPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileSpawnAnimationPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileSpawnAnimationStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.style == style && (style == .none || snapshot.durationMilliseconds > 0) {
            return false
        }
        let nextDuration = style == .none ? 0 : (snapshot.durationMilliseconds == 0 ? style.defaultDurationMilliseconds : snapshot.durationMilliseconds)
        return persist(TileSpawnAnimationPresetSnapshot(
            style: style,
            durationMilliseconds: nextDuration,
            reduceMotionOverride: snapshot.reduceMotionOverride
        ))
    }

    @discardableResult
    public func selectDurationMilliseconds(_ duration: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != .none else {
            return false
        }
        guard TileSpawnAnimationPresetSnapshot.allowedDurationsMilliseconds.contains(duration) else {
            return false
        }
        guard snapshot.durationMilliseconds != duration else {
            return false
        }
        return persist(TileSpawnAnimationPresetSnapshot(
            style: snapshot.style,
            durationMilliseconds: duration,
            reduceMotionOverride: snapshot.reduceMotionOverride
        ))
    }

    @discardableResult
    public func setReduceMotionOverride(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != .none else {
            return false
        }
        guard snapshot.reduceMotionOverride != enabled else {
            return false
        }
        return persist(TileSpawnAnimationPresetSnapshot(
            style: snapshot.style,
            durationMilliseconds: snapshot.durationMilliseconds,
            reduceMotionOverride: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TileSpawnAnimationPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileSpawnAnimationPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileSpawnAnimationPresetError {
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
public enum TileSpawnAnimationPresetVisualState: Equatable, Sendable {
    case instant
    case animated
    case reducedMotion
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileSpawnAnimationPresetCardView: View {
    public let snapshot: TileSpawnAnimationPresetSnapshot
    public let onSelectStyle: ((TileSpawnAnimationStyle) -> Void)?
    public let onSelectDuration: ((Int) -> Void)?
    public let onToggleReduceMotion: (() -> Void)?

    public init(
        snapshot: TileSpawnAnimationPresetSnapshot,
        onSelectStyle: ((TileSpawnAnimationStyle) -> Void)? = nil,
        onSelectDuration: ((Int) -> Void)? = nil,
        onToggleReduceMotion: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onSelectDuration = onSelectDuration
        self.onToggleReduceMotion = onToggleReduceMotion
    }

    public var visualState: TileSpawnAnimationPresetVisualState {
        if snapshot.style == .none || snapshot.durationMilliseconds == 0 {
            return .instant
        }
        if snapshot.reduceMotionOverride {
            return .reducedMotion
        }
        return .animated
    }

    public var reduceMotionButtonLabel: String {
        if snapshot.style == .none {
            return "Reduce Motion: Disabled"
        }
        return snapshot.reduceMotionOverride ? "Reduce Motion: On" : "Reduce Motion: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile spawn animation: \(snapshot.statusLabel)"]
        if snapshot.style != .none && snapshot.reduceMotionOverride {
            parts.append("Reduce motion override enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Spawn Animation")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileSpawnAnimationStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 6) {
                ForEach(TileSpawnAnimationPresetSnapshot.allowedDurationsMilliseconds, id: \.self) { duration in
                    Button(action: { onSelectDuration?(duration) }) {
                        Text("\(duration)ms")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                    }
                    .disabled(snapshot.style == .none)
                }
            }

            Button(action: { onToggleReduceMotion?() }) {
                Text(reduceMotionButtonLabel)
                    .font(.caption)
            }
            .disabled(snapshot.style == .none)
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileSpawnAnimationPresetErrorBannerView: View {
    public let error: TileSpawnAnimationPresetError
    public let onReset: (() -> Void)?

    public init(error: TileSpawnAnimationPresetError, onReset: (() -> Void)? = nil) {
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
