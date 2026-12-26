import Foundation

public enum TileEdgeGlintStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case crisp
    case spark

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .crisp:
            return "Crisp"
        case .spark:
            return "Spark"
        }
    }

    public var glintOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .subtle:
            return 0.1
        case .crisp:
            return 0.22
        case .spark:
            return 0.34
        }
    }
}

public struct TileEdgeGlintPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileEdgeGlintStyle
    public let boostOnHighTiles: Bool
    public let muteInReducedMotion: Bool

    public init(
        style: TileEdgeGlintStyle = .subtle,
        boostOnHighTiles: Bool = true,
        muteInReducedMotion: Bool = true
    ) {
        self.style = style
        self.boostOnHighTiles = boostOnHighTiles
        self.muteInReducedMotion = muteInReducedMotion
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveGlintOpacity(tileValue: Int = 2, reduceMotion: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.glintOpacity
        if boostOnHighTiles && tileValue >= 512 {
            value *= 1.15
        }
        if muteInReducedMotion && reduceMotion {
            value *= 0.5
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if boostOnHighTiles {
            suffixes.append("high-boost")
        }
        if muteInReducedMotion {
            suffixes.append("motion-mute")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileEdgeGlintPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile edge glint preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile edge glint preset changes. Please try again."
        }
    }
}

public protocol TileEdgeGlintPresetStore {
    func load() throws -> TileEdgeGlintPresetSnapshot
    func save(_ snapshot: TileEdgeGlintPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileEdgeGlintPresetStore: TileEdgeGlintPresetStore {
    private var snapshot: TileEdgeGlintPresetSnapshot

    public init(initialSnapshot: TileEdgeGlintPresetSnapshot = TileEdgeGlintPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileEdgeGlintPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileEdgeGlintPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileEdgeGlintPresetSnapshot()
    }
}

public final class UserDefaultsTileEdgeGlintPresetStore: TileEdgeGlintPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_edge_glint_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileEdgeGlintPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileEdgeGlintPresetSnapshot()
        }
        do {
            return try decoder.decode(TileEdgeGlintPresetSnapshot.self, from: data)
        } catch {
            throw TileEdgeGlintPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileEdgeGlintPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileEdgeGlintPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileEdgeGlintPresetController {
    private let store: TileEdgeGlintPresetStore
    public private(set) var snapshot: TileEdgeGlintPresetSnapshot
    public private(set) var lastError: TileEdgeGlintPresetError?

    public init(store: TileEdgeGlintPresetStore = InMemoryTileEdgeGlintPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileEdgeGlintPresetError {
            self.snapshot = TileEdgeGlintPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileEdgeGlintPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileEdgeGlintStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileEdgeGlintPresetSnapshot(
            style: style,
            boostOnHighTiles: snapshot.boostOnHighTiles,
            muteInReducedMotion: snapshot.muteInReducedMotion
        )
        return persist(next)
    }

    @discardableResult
    public func setBoostOnHighTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.boostOnHighTiles != enabled else {
            return false
        }
        let next = TileEdgeGlintPresetSnapshot(
            style: snapshot.style,
            boostOnHighTiles: enabled,
            muteInReducedMotion: snapshot.muteInReducedMotion
        )
        return persist(next)
    }

    @discardableResult
    public func setMuteInReducedMotion(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.muteInReducedMotion != enabled else {
            return false
        }
        let next = TileEdgeGlintPresetSnapshot(
            style: snapshot.style,
            boostOnHighTiles: snapshot.boostOnHighTiles,
            muteInReducedMotion: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileEdgeGlintPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileEdgeGlintPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileEdgeGlintPresetError {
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

public enum TileEdgeGlintPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileEdgeGlintPresetCardView: View {
    public let snapshot: TileEdgeGlintPresetSnapshot
    public let onSelectStyle: ((TileEdgeGlintStyle) -> Void)?
    public let onToggleBoostOnHighTiles: (() -> Void)?
    public let onToggleMuteInReducedMotion: (() -> Void)?

    public init(
        snapshot: TileEdgeGlintPresetSnapshot,
        onSelectStyle: ((TileEdgeGlintStyle) -> Void)? = nil,
        onToggleBoostOnHighTiles: (() -> Void)? = nil,
        onToggleMuteInReducedMotion: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleBoostOnHighTiles = onToggleBoostOnHighTiles
        self.onToggleMuteInReducedMotion = onToggleMuteInReducedMotion
    }

    public var visualState: TileEdgeGlintPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .subtle:
            return .light
        case .crisp, .spark:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tile Boost: Disabled"
        }
        return snapshot.boostOnHighTiles ? "High Tile Boost: On" : "High Tile Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Motion Mute: Disabled"
        }
        return snapshot.muteInReducedMotion ? "Motion Mute: On" : "Motion Mute: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile edge glint: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.boostOnHighTiles {
            parts.append("Boosted on high-value tiles")
        }
        if snapshot.muteInReducedMotion {
            parts.append("Muted when reduce motion is enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Edge Glint")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileEdgeGlintStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBoostOnHighTiles?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleMuteInReducedMotion?() }) {
                    Text(secondToggleButtonLabel)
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
public struct TileEdgeGlintPresetErrorBannerView: View {
    public let error: TileEdgeGlintPresetError
    public let onReset: (() -> Void)?

    public init(error: TileEdgeGlintPresetError, onReset: (() -> Void)? = nil) {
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
