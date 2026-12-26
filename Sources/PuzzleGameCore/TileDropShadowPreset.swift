import Foundation

public enum TileDropShadowDepth: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case soft
    case medium
    case deep

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .soft:
            return "Soft"
        case .medium:
            return "Medium"
        case .deep:
            return "Deep"
        }
    }

    public var radiusPoints: Double {
        switch self {
        case .none:
            return 0.0
        case .soft:
            return 2.0
        case .medium:
            return 4.5
        case .deep:
            return 7.5
        }
    }
}

public struct TileDropShadowPresetSnapshot: Codable, Equatable, Sendable {
    public let depth: TileDropShadowDepth
    public let reduceInDarkMode: Bool
    public let highTilesOnly: Bool

    public init(
        depth: TileDropShadowDepth = .soft,
        reduceInDarkMode: Bool = true,
        highTilesOnly: Bool = false
    ) {
        self.depth = depth
        self.reduceInDarkMode = reduceInDarkMode
        self.highTilesOnly = highTilesOnly
    }

    public var isEnabled: Bool {
        depth != .none
    }

    public func effectiveRadiusPoints(isDarkMode: Bool = false, isHighValueTile: Bool = true) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if highTilesOnly && !isHighValueTile {
            return 0.0
        }
        if reduceInDarkMode && isDarkMode {
            return max(1.0, depth.radiusPoints * 0.5)
        }
        return depth.radiusPoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "None"
        }
        var suffixes: [String] = []
        if reduceInDarkMode {
            suffixes.append("dark-soft")
        }
        if highTilesOnly {
            suffixes.append("high-tiles-only")
        }
        if suffixes.isEmpty {
            return depth.displayName
        }
        return "\(depth.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileDropShadowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile drop shadow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile drop shadow preset changes. Please try again."
        }
    }
}

public protocol TileDropShadowPresetStore {
    func load() throws -> TileDropShadowPresetSnapshot
    func save(_ snapshot: TileDropShadowPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileDropShadowPresetStore: TileDropShadowPresetStore {
    private var snapshot: TileDropShadowPresetSnapshot

    public init(initialSnapshot: TileDropShadowPresetSnapshot = TileDropShadowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileDropShadowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileDropShadowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileDropShadowPresetSnapshot()
    }
}

public final class UserDefaultsTileDropShadowPresetStore: TileDropShadowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_drop_shadow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileDropShadowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileDropShadowPresetSnapshot()
        }
        do {
            return try decoder.decode(TileDropShadowPresetSnapshot.self, from: data)
        } catch {
            throw TileDropShadowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileDropShadowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileDropShadowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileDropShadowPresetController {
    private let store: TileDropShadowPresetStore
    public private(set) var snapshot: TileDropShadowPresetSnapshot
    public private(set) var lastError: TileDropShadowPresetError?

    public init(store: TileDropShadowPresetStore = InMemoryTileDropShadowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileDropShadowPresetError {
            self.snapshot = TileDropShadowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileDropShadowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectDepth(_ depth: TileDropShadowDepth) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.depth != depth else {
            return false
        }
        let next = TileDropShadowPresetSnapshot(
            depth: depth,
            reduceInDarkMode: snapshot.reduceInDarkMode,
            highTilesOnly: snapshot.highTilesOnly
        )
        return persist(next)
    }

    @discardableResult
    public func setReduceInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.reduceInDarkMode != enabled else {
            return false
        }
        let next = TileDropShadowPresetSnapshot(
            depth: snapshot.depth,
            reduceInDarkMode: enabled,
            highTilesOnly: snapshot.highTilesOnly
        )
        return persist(next)
    }

    @discardableResult
    public func setHighTilesOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.highTilesOnly != enabled else {
            return false
        }
        let next = TileDropShadowPresetSnapshot(
            depth: snapshot.depth,
            reduceInDarkMode: snapshot.reduceInDarkMode,
            highTilesOnly: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileDropShadowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileDropShadowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileDropShadowPresetError {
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

public enum TileDropShadowPresetVisualState: Equatable, Sendable {
    case flat
    case subtle
    case lifted
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileDropShadowPresetCardView: View {
    public let snapshot: TileDropShadowPresetSnapshot
    public let onSelectDepth: ((TileDropShadowDepth) -> Void)?
    public let onToggleReduceInDarkMode: (() -> Void)?
    public let onToggleHighTilesOnly: (() -> Void)?

    public init(
        snapshot: TileDropShadowPresetSnapshot,
        onSelectDepth: ((TileDropShadowDepth) -> Void)? = nil,
        onToggleReduceInDarkMode: (() -> Void)? = nil,
        onToggleHighTilesOnly: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectDepth = onSelectDepth
        self.onToggleReduceInDarkMode = onToggleReduceInDarkMode
        self.onToggleHighTilesOnly = onToggleHighTilesOnly
    }

    public var visualState: TileDropShadowPresetVisualState {
        switch snapshot.depth {
        case .none:
            return .flat
        case .soft:
            return .subtle
        case .medium, .deep:
            return .lifted
        }
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.reduceInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var highTilesButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tiles Only: Disabled"
        }
        return snapshot.highTilesOnly ? "High Tiles Only: On" : "High Tiles Only: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile drop shadow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.reduceInDarkMode {
            parts.append("Reduced in dark mode")
        }
        if snapshot.highTilesOnly {
            parts.append("Applied to high-value tiles only")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Drop Shadow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileDropShadowDepth.allCases, id: \.self) { depth in
                    Button(action: { onSelectDepth?(depth) }) {
                        Text(depth.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleReduceInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleHighTilesOnly?() }) {
                    Text(highTilesButtonLabel)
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
public struct TileDropShadowPresetErrorBannerView: View {
    public let error: TileDropShadowPresetError
    public let onReset: (() -> Void)?

    public init(error: TileDropShadowPresetError, onReset: (() -> Void)? = nil) {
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
