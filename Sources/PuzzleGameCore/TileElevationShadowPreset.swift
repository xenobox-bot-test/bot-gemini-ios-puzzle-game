import Foundation

public enum TileElevationShadowOption: String, Codable, Equatable, Sendable, CaseIterable {
    case flat
    case soft
    case lifted
    case deep

    public var displayName: String {
        switch self {
        case .flat:
            return "Flat"
        case .soft:
            return "Soft"
        case .lifted:
            return "Lifted"
        case .deep:
            return "Deep"
        }
    }

    public var shadowRadiusPoints: Double {
        switch self {
        case .flat:
            return 0.0
        case .soft:
            return 2.0
        case .lifted:
            return 5.0
        case .deep:
            return 9.0
        }
    }
}

public struct TileElevationShadowPresetSnapshot: Codable, Equatable, Sendable {
    public let depth: TileElevationShadowOption
    public let flattenInDarkMode: Bool
    public let emphasizeHighValueTiles: Bool

    public init(
        depth: TileElevationShadowOption = .soft,
        flattenInDarkMode: Bool = false,
        emphasizeHighValueTiles: Bool = true
    ) {
        self.depth = depth
        self.flattenInDarkMode = flattenInDarkMode
        self.emphasizeHighValueTiles = emphasizeHighValueTiles
    }

    public var hasShadow: Bool {
        depth != .flat
    }

    public func effectiveShadowRadius(isDarkMode: Bool = false, tileValue: Int = 2) -> Double {
        guard hasShadow else {
            return 0.0
        }
        if flattenInDarkMode && isDarkMode {
            return 0.0
        }
        var radius = depth.shadowRadiusPoints
        if emphasizeHighValueTiles && tileValue >= 128 {
            radius += 2.0
        }
        return radius
    }

    public var statusLabel: String {
        guard hasShadow else {
            return "Flat"
        }
        var flags: [String] = []
        if flattenInDarkMode {
            flags.append("dark-flat")
        }
        if emphasizeHighValueTiles {
            flags.append("high-tile-boost")
        }
        guard !flags.isEmpty else {
            return depth.displayName
        }
        return "\(depth.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum TileElevationShadowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile elevation shadow settings could not be loaded."
        case .saveFailed:
            return "Tile elevation shadow settings could not be saved."
        }
    }
}

public protocol TileElevationShadowPresetStore {
    func load() throws -> TileElevationShadowPresetSnapshot
    func save(_ snapshot: TileElevationShadowPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileElevationShadowPresetStore: TileElevationShadowPresetStore {
    private var snapshot: TileElevationShadowPresetSnapshot

    public init(initialSnapshot: TileElevationShadowPresetSnapshot = TileElevationShadowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileElevationShadowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileElevationShadowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileElevationShadowPresetSnapshot()
    }
}

public final class UserDefaultsTileElevationShadowPresetStore: TileElevationShadowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_elevation_shadow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileElevationShadowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileElevationShadowPresetSnapshot()
        }
        do {
            return try decoder.decode(TileElevationShadowPresetSnapshot.self, from: data)
        } catch {
            throw TileElevationShadowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileElevationShadowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileElevationShadowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileElevationShadowPresetController {
    private let store: TileElevationShadowPresetStore
    public private(set) var snapshot: TileElevationShadowPresetSnapshot
    public private(set) var lastError: TileElevationShadowPresetError?

    public init(store: TileElevationShadowPresetStore = InMemoryTileElevationShadowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileElevationShadowPresetError {
            self.snapshot = TileElevationShadowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileElevationShadowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectDepth(_ depth: TileElevationShadowOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.depth != depth else {
            return false
        }
        return persist(TileElevationShadowPresetSnapshot(
            depth: depth,
            flattenInDarkMode: snapshot.flattenInDarkMode,
            emphasizeHighValueTiles: snapshot.emphasizeHighValueTiles
        ))
    }

    @discardableResult
    public func setFlattenInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hasShadow else {
            return false
        }
        guard snapshot.flattenInDarkMode != enabled else {
            return false
        }
        return persist(TileElevationShadowPresetSnapshot(
            depth: snapshot.depth,
            flattenInDarkMode: enabled,
            emphasizeHighValueTiles: snapshot.emphasizeHighValueTiles
        ))
    }

    @discardableResult
    public func setEmphasizeHighValueTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hasShadow else {
            return false
        }
        guard snapshot.emphasizeHighValueTiles != enabled else {
            return false
        }
        return persist(TileElevationShadowPresetSnapshot(
            depth: snapshot.depth,
            flattenInDarkMode: snapshot.flattenInDarkMode,
            emphasizeHighValueTiles: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TileElevationShadowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileElevationShadowPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileElevationShadowPresetError {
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
public enum TileElevationShadowPresetVisualState: Equatable, Sendable {
    case grounded
    case subtle
    case elevated
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileElevationShadowPresetCardView: View {
    public let snapshot: TileElevationShadowPresetSnapshot
    public let onSelectDepth: ((TileElevationShadowOption) -> Void)?
    public let onToggleFlattenInDarkMode: (() -> Void)?
    public let onToggleEmphasizeHighValueTiles: (() -> Void)?

    public init(
        snapshot: TileElevationShadowPresetSnapshot,
        onSelectDepth: ((TileElevationShadowOption) -> Void)? = nil,
        onToggleFlattenInDarkMode: (() -> Void)? = nil,
        onToggleEmphasizeHighValueTiles: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectDepth = onSelectDepth
        self.onToggleFlattenInDarkMode = onToggleFlattenInDarkMode
        self.onToggleEmphasizeHighValueTiles = onToggleEmphasizeHighValueTiles
    }

    public var visualState: TileElevationShadowPresetVisualState {
        switch snapshot.depth {
        case .flat:
            return .grounded
        case .soft:
            return .subtle
        case .lifted, .deep:
            return .elevated
        }
    }

    public var accessibilitySummary: String {
        var parts = ["Tile elevation shadow: \(snapshot.statusLabel)"]
        guard snapshot.hasShadow else {
            return parts[0]
        }
        if snapshot.flattenInDarkMode {
            parts.append("Flattened in dark mode")
        }
        if snapshot.emphasizeHighValueTiles {
            parts.append("High-value tiles emphasized")
        }
        return parts.joined(separator: ". ")
    }

    public var darkFlatButtonLabel: String {
        guard snapshot.hasShadow else {
            return "Dark Flat: Disabled"
        }
        return snapshot.flattenInDarkMode ? "Dark Flat: On" : "Dark Flat: Off"
    }

    public var highTileBoostButtonLabel: String {
        guard snapshot.hasShadow else {
            return "High-Tile Boost: Disabled"
        }
        return snapshot.emphasizeHighValueTiles ? "High-Tile Boost: On" : "High-Tile Boost: Off"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Elevation Shadow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileElevationShadowOption.allCases, id: \.self) { depth in
                    Button(action: { onSelectDepth?(depth) }) {
                        Text(depth.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleFlattenInDarkMode?() }) {
                    Text(darkFlatButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.hasShadow)
                Button(action: { onToggleEmphasizeHighValueTiles?() }) {
                    Text(highTileBoostButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.hasShadow)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileElevationShadowPresetErrorBannerView: View {
    public let error: TileElevationShadowPresetError
    public let onReset: (() -> Void)?

    public init(error: TileElevationShadowPresetError, onReset: (() -> Void)? = nil) {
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
