import Foundation

public enum TileInnerShadowDepth: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case medium
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .medium:
            return "Medium"
        case .deep:
            return "Deep"
        }
    }

    public var opacityLevel: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 0.14
        case .medium:
            return 0.24
        case .deep:
            return 0.36
        }
    }
}

public struct TileInnerShadowPresetSnapshot: Codable, Equatable, Sendable {
    public let depth: TileInnerShadowDepth
    public let bottomEdgeOnly: Bool
    public let softenInDarkMode: Bool

    public init(
        depth: TileInnerShadowDepth = .soft,
        bottomEdgeOnly: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.depth = depth
        self.bottomEdgeOnly = bottomEdgeOnly
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        depth != .off
    }

    public func effectiveOpacity(isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if softenInDarkMode && isDarkMode {
            return depth.opacityLevel * 0.65
        }
        return depth.opacityLevel
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if bottomEdgeOnly {
            suffixes.append("bottom-edge")
        }
        if softenInDarkMode {
            suffixes.append("dark-soft")
        }
        if suffixes.isEmpty {
            return depth.displayName
        }
        return "\(depth.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileInnerShadowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile inner shadow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile inner shadow preset changes. Please try again."
        }
    }
}

public protocol TileInnerShadowPresetStore {
    func load() throws -> TileInnerShadowPresetSnapshot
    func save(_ snapshot: TileInnerShadowPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileInnerShadowPresetStore: TileInnerShadowPresetStore {
    private var snapshot: TileInnerShadowPresetSnapshot

    public init(initialSnapshot: TileInnerShadowPresetSnapshot = TileInnerShadowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileInnerShadowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileInnerShadowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileInnerShadowPresetSnapshot()
    }
}

public final class UserDefaultsTileInnerShadowPresetStore: TileInnerShadowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_inner_shadow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileInnerShadowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileInnerShadowPresetSnapshot()
        }
        do {
            return try decoder.decode(TileInnerShadowPresetSnapshot.self, from: data)
        } catch {
            throw TileInnerShadowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileInnerShadowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileInnerShadowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileInnerShadowPresetController {
    private let store: TileInnerShadowPresetStore
    public private(set) var snapshot: TileInnerShadowPresetSnapshot
    public private(set) var lastError: TileInnerShadowPresetError?

    public init(store: TileInnerShadowPresetStore = InMemoryTileInnerShadowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileInnerShadowPresetError {
            self.snapshot = TileInnerShadowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileInnerShadowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectDepth(_ depth: TileInnerShadowDepth) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.depth != depth else {
            return false
        }
        let next = TileInnerShadowPresetSnapshot(
            depth: depth,
            bottomEdgeOnly: snapshot.bottomEdgeOnly,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setBottomEdgeOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.bottomEdgeOnly != enabled else {
            return false
        }
        let next = TileInnerShadowPresetSnapshot(
            depth: snapshot.depth,
            bottomEdgeOnly: enabled,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenInDarkMode != enabled else {
            return false
        }
        let next = TileInnerShadowPresetSnapshot(
            depth: snapshot.depth,
            bottomEdgeOnly: snapshot.bottomEdgeOnly,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileInnerShadowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileInnerShadowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileInnerShadowPresetError {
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

public enum TileInnerShadowPresetVisualState: Equatable, Sendable {
    case off
    case light
    case carved
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileInnerShadowPresetCardView: View {
    public let snapshot: TileInnerShadowPresetSnapshot
    public let onSelectDepth: ((TileInnerShadowDepth) -> Void)?
    public let onToggleBottomEdgeOnly: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileInnerShadowPresetSnapshot,
        onSelectDepth: ((TileInnerShadowDepth) -> Void)? = nil,
        onToggleBottomEdgeOnly: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectDepth = onSelectDepth
        self.onToggleBottomEdgeOnly = onToggleBottomEdgeOnly
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileInnerShadowPresetVisualState {
        switch snapshot.depth {
        case .off:
            return .off
        case .soft:
            return .light
        case .medium, .deep:
            return .carved
        }
    }

    public var bottomEdgeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Bottom Edge: Disabled"
        }
        return snapshot.bottomEdgeOnly ? "Bottom Edge: On" : "Bottom Edge: Off"
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile inner shadow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.bottomEdgeOnly {
            parts.append("Applied along the bottom edge only")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Inner Shadow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileInnerShadowDepth.allCases, id: \.self) { depth in
                    Button(action: { onSelectDepth?(depth) }) {
                        Text(depth.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBottomEdgeOnly?() }) {
                    Text(bottomEdgeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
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
public struct TileInnerShadowPresetErrorBannerView: View {
    public let error: TileInnerShadowPresetError
    public let onReset: (() -> Void)?

    public init(error: TileInnerShadowPresetError, onReset: (() -> Void)? = nil) {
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
