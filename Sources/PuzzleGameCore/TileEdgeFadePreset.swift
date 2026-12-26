import Foundation

public enum TileEdgeFadeStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case smooth
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .smooth:
            return "Smooth"
        case .deep:
            return "Deep"
        }
    }

    public var fadeOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 0.08
        case .smooth:
            return 0.16
        case .deep:
            return 0.28
        }
    }
}

public struct TileEdgeFadePresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileEdgeFadeStyle
    public let softenLowTiles: Bool
    public let reduceWhenPaused: Bool

    public init(
        style: TileEdgeFadeStyle = .soft,
        softenLowTiles: Bool = true,
        reduceWhenPaused: Bool = true
    ) {
        self.style = style
        self.softenLowTiles = softenLowTiles
        self.reduceWhenPaused = reduceWhenPaused
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveFadeOpacity(tileValue: Int = 64, isPaused: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.fadeOpacity
        if softenLowTiles && tileValue <= 16 {
            value *= 1.15
        }
        if reduceWhenPaused && isPaused {
            value *= 0.65
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if softenLowTiles {
            suffixes.append("low-soften")
        }
        if reduceWhenPaused {
            suffixes.append("pause-reduce")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileEdgeFadePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile edge fade preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile edge fade preset changes. Please try again."
        }
    }
}

public protocol TileEdgeFadePresetStore {
    func load() throws -> TileEdgeFadePresetSnapshot
    func save(_ snapshot: TileEdgeFadePresetSnapshot) throws
    func clear()
}

public final class InMemoryTileEdgeFadePresetStore: TileEdgeFadePresetStore {
    private var snapshot: TileEdgeFadePresetSnapshot

    public init(initialSnapshot: TileEdgeFadePresetSnapshot = TileEdgeFadePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileEdgeFadePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileEdgeFadePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileEdgeFadePresetSnapshot()
    }
}

public final class UserDefaultsTileEdgeFadePresetStore: TileEdgeFadePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_edge_fade_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileEdgeFadePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileEdgeFadePresetSnapshot()
        }
        do {
            return try decoder.decode(TileEdgeFadePresetSnapshot.self, from: data)
        } catch {
            throw TileEdgeFadePresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileEdgeFadePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileEdgeFadePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileEdgeFadePresetController {
    private let store: TileEdgeFadePresetStore
    public private(set) var snapshot: TileEdgeFadePresetSnapshot
    public private(set) var lastError: TileEdgeFadePresetError?

    public init(store: TileEdgeFadePresetStore = InMemoryTileEdgeFadePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileEdgeFadePresetError {
            self.snapshot = TileEdgeFadePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileEdgeFadePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileEdgeFadeStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileEdgeFadePresetSnapshot(
            style: style,
            softenLowTiles: snapshot.softenLowTiles,
            reduceWhenPaused: snapshot.reduceWhenPaused
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenLowTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenLowTiles != enabled else {
            return false
        }
        let next = TileEdgeFadePresetSnapshot(
            style: snapshot.style,
            softenLowTiles: enabled,
            reduceWhenPaused: snapshot.reduceWhenPaused
        )
        return persist(next)
    }

    @discardableResult
    public func setReduceWhenPaused(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.reduceWhenPaused != enabled else {
            return false
        }
        let next = TileEdgeFadePresetSnapshot(
            style: snapshot.style,
            softenLowTiles: snapshot.softenLowTiles,
            reduceWhenPaused: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileEdgeFadePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileEdgeFadePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileEdgeFadePresetError {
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

public enum TileEdgeFadePresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileEdgeFadePresetCardView: View {
    public let snapshot: TileEdgeFadePresetSnapshot
    public let onSelectStyle: ((TileEdgeFadeStyle) -> Void)?
    public let onToggleSoftenLowTiles: (() -> Void)?
    public let onToggleReduceWhenPaused: (() -> Void)?

    public init(
        snapshot: TileEdgeFadePresetSnapshot,
        onSelectStyle: ((TileEdgeFadeStyle) -> Void)? = nil,
        onToggleSoftenLowTiles: (() -> Void)? = nil,
        onToggleReduceWhenPaused: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleSoftenLowTiles = onToggleSoftenLowTiles
        self.onToggleReduceWhenPaused = onToggleReduceWhenPaused
    }

    public var visualState: TileEdgeFadePresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .soft:
            return .light
        case .smooth, .deep:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Low Tile Soften: Disabled"
        }
        return snapshot.softenLowTiles ? "Low Tile Soften: On" : "Low Tile Soften: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Pause Reduce: Disabled"
        }
        return snapshot.reduceWhenPaused ? "Pause Reduce: On" : "Pause Reduce: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile edge fade: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.softenLowTiles {
            parts.append("Softened on low-value tiles")
        }
        if snapshot.reduceWhenPaused {
            parts.append("Reduced while paused")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Edge Fade")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileEdgeFadeStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleSoftenLowTiles?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleReduceWhenPaused?() }) {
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
public struct TileEdgeFadePresetErrorBannerView: View {
    public let error: TileEdgeFadePresetError
    public let onReset: (() -> Void)?

    public init(error: TileEdgeFadePresetError, onReset: (() -> Void)? = nil) {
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
