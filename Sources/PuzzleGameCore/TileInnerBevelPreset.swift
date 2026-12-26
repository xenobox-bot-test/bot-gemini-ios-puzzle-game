import Foundation

public enum TileInnerBevelDepth: String, Codable, Equatable, Sendable, CaseIterable {
    case flat
    case subtle
    case sculpted
    case deep

    public var displayName: String {
        switch self {
        case .flat:
            return "Flat"
        case .subtle:
            return "Subtle"
        case .sculpted:
            return "Sculpted"
        case .deep:
            return "Deep"
        }
    }

    public var insetPoints: Double {
        switch self {
        case .flat:
            return 0.0
        case .subtle:
            return 1.0
        case .sculpted:
            return 2.0
        case .deep:
            return 3.5
        }
    }
}

public struct TileInnerBevelPresetSnapshot: Codable, Equatable, Sendable {
    public let depth: TileInnerBevelDepth
    public let flipInDarkMode: Bool
    public let softenLowValueTiles: Bool

    public init(
        depth: TileInnerBevelDepth = .subtle,
        flipInDarkMode: Bool = false,
        softenLowValueTiles: Bool = true
    ) {
        self.depth = depth
        self.flipInDarkMode = flipInDarkMode
        self.softenLowValueTiles = softenLowValueTiles
    }

    public var isEnabled: Bool {
        depth != .flat
    }

    public func effectiveInsetPoints(isDarkMode: Bool = false, isLowValueTile: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var inset = depth.insetPoints
        if softenLowValueTiles && isLowValueTile {
            inset *= 0.5
        }
        if flipInDarkMode && isDarkMode {
            inset = -inset
        }
        return inset
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Flat"
        }
        var suffixes: [String] = []
        if flipInDarkMode {
            suffixes.append("dark-flip")
        }
        if softenLowValueTiles {
            suffixes.append("soft-low")
        }
        if suffixes.isEmpty {
            return depth.displayName
        }
        return "\(depth.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileInnerBevelPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile inner bevel preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile inner bevel preset changes. Please try again."
        }
    }
}

public protocol TileInnerBevelPresetStore {
    func load() throws -> TileInnerBevelPresetSnapshot
    func save(_ snapshot: TileInnerBevelPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileInnerBevelPresetStore: TileInnerBevelPresetStore {
    private var snapshot: TileInnerBevelPresetSnapshot

    public init(initialSnapshot: TileInnerBevelPresetSnapshot = TileInnerBevelPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileInnerBevelPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileInnerBevelPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileInnerBevelPresetSnapshot()
    }
}

public final class UserDefaultsTileInnerBevelPresetStore: TileInnerBevelPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_inner_bevel_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileInnerBevelPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileInnerBevelPresetSnapshot()
        }
        do {
            return try decoder.decode(TileInnerBevelPresetSnapshot.self, from: data)
        } catch {
            throw TileInnerBevelPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileInnerBevelPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileInnerBevelPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileInnerBevelPresetController {
    private let store: TileInnerBevelPresetStore
    public private(set) var snapshot: TileInnerBevelPresetSnapshot
    public private(set) var lastError: TileInnerBevelPresetError?

    public init(store: TileInnerBevelPresetStore = InMemoryTileInnerBevelPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileInnerBevelPresetError {
            self.snapshot = TileInnerBevelPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileInnerBevelPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectDepth(_ depth: TileInnerBevelDepth) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.depth != depth else {
            return false
        }
        let next = TileInnerBevelPresetSnapshot(
            depth: depth,
            flipInDarkMode: snapshot.flipInDarkMode,
            softenLowValueTiles: snapshot.softenLowValueTiles
        )
        return persist(next)
    }

    @discardableResult
    public func setFlipInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.flipInDarkMode != enabled else {
            return false
        }
        let next = TileInnerBevelPresetSnapshot(
            depth: snapshot.depth,
            flipInDarkMode: enabled,
            softenLowValueTiles: snapshot.softenLowValueTiles
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenLowValueTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenLowValueTiles != enabled else {
            return false
        }
        let next = TileInnerBevelPresetSnapshot(
            depth: snapshot.depth,
            flipInDarkMode: snapshot.flipInDarkMode,
            softenLowValueTiles: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileInnerBevelPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileInnerBevelPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileInnerBevelPresetError {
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

public enum TileInnerBevelPresetVisualState: Equatable, Sendable {
    case flat
    case gentle
    case carved
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileInnerBevelPresetCardView: View {
    public let snapshot: TileInnerBevelPresetSnapshot
    public let onSelectDepth: ((TileInnerBevelDepth) -> Void)?
    public let onToggleFlipInDarkMode: (() -> Void)?
    public let onToggleSoftenLowValueTiles: (() -> Void)?

    public init(
        snapshot: TileInnerBevelPresetSnapshot,
        onSelectDepth: ((TileInnerBevelDepth) -> Void)? = nil,
        onToggleFlipInDarkMode: (() -> Void)? = nil,
        onToggleSoftenLowValueTiles: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectDepth = onSelectDepth
        self.onToggleFlipInDarkMode = onToggleFlipInDarkMode
        self.onToggleSoftenLowValueTiles = onToggleSoftenLowValueTiles
    }

    public var visualState: TileInnerBevelPresetVisualState {
        switch snapshot.depth {
        case .flat:
            return .flat
        case .subtle:
            return .gentle
        case .sculpted, .deep:
            return .carved
        }
    }

    public var darkFlipButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Flip: Disabled"
        }
        return snapshot.flipInDarkMode ? "Dark Flip: On" : "Dark Flip: Off"
    }

    public var softLowButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Soft Low Tiles: Disabled"
        }
        return snapshot.softenLowValueTiles ? "Soft Low Tiles: On" : "Soft Low Tiles: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile inner bevel: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.flipInDarkMode {
            parts.append("Flipped in dark mode")
        }
        if snapshot.softenLowValueTiles {
            parts.append("Softened on low-value tiles")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Inner Bevel")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileInnerBevelDepth.allCases, id: \.self) { depth in
                    Button(action: { onSelectDepth?(depth) }) {
                        Text(depth.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleFlipInDarkMode?() }) {
                    Text(darkFlipButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenLowValueTiles?() }) {
                    Text(softLowButtonLabel)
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
public struct TileInnerBevelPresetErrorBannerView: View {
    public let error: TileInnerBevelPresetError
    public let onReset: (() -> Void)?

    public init(error: TileInnerBevelPresetError, onReset: (() -> Void)? = nil) {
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
