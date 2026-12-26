import Foundation

public enum TileMatteFinishStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case light
    case velvet
    case chalk

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .light:
            return "Light"
        case .velvet:
            return "Velvet"
        case .chalk:
            return "Chalk"
        }
    }

    public var matteStrength: Double {
        switch self {
        case .off:
            return 0.0
        case .light:
            return 0.12
        case .velvet:
            return 0.24
        case .chalk:
            return 0.36
        }
    }
}

public struct TileMatteFinishPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileMatteFinishStyle
    public let enhanceLowTiles: Bool
    public let reduceWhenPaused: Bool

    public init(
        style: TileMatteFinishStyle = .light,
        enhanceLowTiles: Bool = true,
        reduceWhenPaused: Bool = true
    ) {
        self.style = style
        self.enhanceLowTiles = enhanceLowTiles
        self.reduceWhenPaused = reduceWhenPaused
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveMatteStrength(tileValue: Int = 64, isPaused: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.matteStrength
        if enhanceLowTiles && tileValue <= 16 {
            value *= 1.2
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
        if enhanceLowTiles {
            suffixes.append("low-boost")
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

public enum TileMatteFinishPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile matte finish preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile matte finish preset changes. Please try again."
        }
    }
}

public protocol TileMatteFinishPresetStore {
    func load() throws -> TileMatteFinishPresetSnapshot
    func save(_ snapshot: TileMatteFinishPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileMatteFinishPresetStore: TileMatteFinishPresetStore {
    private var snapshot: TileMatteFinishPresetSnapshot

    public init(initialSnapshot: TileMatteFinishPresetSnapshot = TileMatteFinishPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileMatteFinishPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileMatteFinishPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileMatteFinishPresetSnapshot()
    }
}

public final class UserDefaultsTileMatteFinishPresetStore: TileMatteFinishPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_matte_finish_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileMatteFinishPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileMatteFinishPresetSnapshot()
        }
        do {
            return try decoder.decode(TileMatteFinishPresetSnapshot.self, from: data)
        } catch {
            throw TileMatteFinishPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileMatteFinishPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileMatteFinishPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileMatteFinishPresetController {
    private let store: TileMatteFinishPresetStore
    public private(set) var snapshot: TileMatteFinishPresetSnapshot
    public private(set) var lastError: TileMatteFinishPresetError?

    public init(store: TileMatteFinishPresetStore = InMemoryTileMatteFinishPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileMatteFinishPresetError {
            self.snapshot = TileMatteFinishPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileMatteFinishPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileMatteFinishStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileMatteFinishPresetSnapshot(
            style: style,
            enhanceLowTiles: snapshot.enhanceLowTiles,
            reduceWhenPaused: snapshot.reduceWhenPaused
        )
        return persist(next)
    }

    @discardableResult
    public func setEnhanceLowTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.enhanceLowTiles != enabled else {
            return false
        }
        let next = TileMatteFinishPresetSnapshot(
            style: snapshot.style,
            enhanceLowTiles: enabled,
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
        let next = TileMatteFinishPresetSnapshot(
            style: snapshot.style,
            enhanceLowTiles: snapshot.enhanceLowTiles,
            reduceWhenPaused: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileMatteFinishPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileMatteFinishPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileMatteFinishPresetError {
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

public enum TileMatteFinishPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileMatteFinishPresetCardView: View {
    public let snapshot: TileMatteFinishPresetSnapshot
    public let onSelectStyle: ((TileMatteFinishStyle) -> Void)?
    public let onToggleEnhanceLowTiles: (() -> Void)?
    public let onToggleReduceWhenPaused: (() -> Void)?

    public init(
        snapshot: TileMatteFinishPresetSnapshot,
        onSelectStyle: ((TileMatteFinishStyle) -> Void)? = nil,
        onToggleEnhanceLowTiles: (() -> Void)? = nil,
        onToggleReduceWhenPaused: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleEnhanceLowTiles = onToggleEnhanceLowTiles
        self.onToggleReduceWhenPaused = onToggleReduceWhenPaused
    }

    public var visualState: TileMatteFinishPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .light:
            return .light
        case .velvet, .chalk:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Low Tile Boost: Disabled"
        }
        return snapshot.enhanceLowTiles ? "Low Tile Boost: On" : "Low Tile Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Pause Reduce: Disabled"
        }
        return snapshot.reduceWhenPaused ? "Pause Reduce: On" : "Pause Reduce: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile matte finish: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.enhanceLowTiles {
            parts.append("Enhanced on low-value tiles")
        }
        if snapshot.reduceWhenPaused {
            parts.append("Reduced while paused")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Matte Finish")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileMatteFinishStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleEnhanceLowTiles?() }) {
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
public struct TileMatteFinishPresetErrorBannerView: View {
    public let error: TileMatteFinishPresetError
    public let onReset: (() -> Void)?

    public init(error: TileMatteFinishPresetError, onReset: (() -> Void)? = nil) {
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
