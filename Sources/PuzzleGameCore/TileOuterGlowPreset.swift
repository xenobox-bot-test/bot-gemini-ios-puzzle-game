import Foundation

public enum TileOuterGlowStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case radiant
    case intense

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .radiant:
            return "Radiant"
        case .intense:
            return "Intense"
        }
    }

    public var glowOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 0.12
        case .radiant:
            return 0.24
        case .intense:
            return 0.36
        }
    }
}

public struct TileOuterGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileOuterGlowStyle
    public let emphasizeHighTiles: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileOuterGlowStyle = .soft,
        emphasizeHighTiles: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.emphasizeHighTiles = emphasizeHighTiles
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveGlowOpacity(tileValue: Int = 2, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.glowOpacity
        if emphasizeHighTiles && tileValue >= 512 {
            value *= 1.15
        }
        if softenInDarkMode && isDarkMode {
            value *= 0.6
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if emphasizeHighTiles {
            suffixes.append("high-boost")
        }
        if softenInDarkMode {
            suffixes.append("dark-soft")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileOuterGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile outer glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile outer glow preset changes. Please try again."
        }
    }
}

public protocol TileOuterGlowPresetStore {
    func load() throws -> TileOuterGlowPresetSnapshot
    func save(_ snapshot: TileOuterGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileOuterGlowPresetStore: TileOuterGlowPresetStore {
    private var snapshot: TileOuterGlowPresetSnapshot

    public init(initialSnapshot: TileOuterGlowPresetSnapshot = TileOuterGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileOuterGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileOuterGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileOuterGlowPresetSnapshot()
    }
}

public final class UserDefaultsTileOuterGlowPresetStore: TileOuterGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_outer_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileOuterGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileOuterGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(TileOuterGlowPresetSnapshot.self, from: data)
        } catch {
            throw TileOuterGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileOuterGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileOuterGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileOuterGlowPresetController {
    private let store: TileOuterGlowPresetStore
    public private(set) var snapshot: TileOuterGlowPresetSnapshot
    public private(set) var lastError: TileOuterGlowPresetError?

    public init(store: TileOuterGlowPresetStore = InMemoryTileOuterGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileOuterGlowPresetError {
            self.snapshot = TileOuterGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileOuterGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileOuterGlowStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileOuterGlowPresetSnapshot(
            style: style,
            emphasizeHighTiles: snapshot.emphasizeHighTiles,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setEmphasizeHighTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.emphasizeHighTiles != enabled else {
            return false
        }
        let next = TileOuterGlowPresetSnapshot(
            style: snapshot.style,
            emphasizeHighTiles: enabled,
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
        let next = TileOuterGlowPresetSnapshot(
            style: snapshot.style,
            emphasizeHighTiles: snapshot.emphasizeHighTiles,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileOuterGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileOuterGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileOuterGlowPresetError {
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

public enum TileOuterGlowPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileOuterGlowPresetCardView: View {
    public let snapshot: TileOuterGlowPresetSnapshot
    public let onSelectStyle: ((TileOuterGlowStyle) -> Void)?
    public let onToggleEmphasizeHighTiles: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileOuterGlowPresetSnapshot,
        onSelectStyle: ((TileOuterGlowStyle) -> Void)? = nil,
        onToggleEmphasizeHighTiles: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleEmphasizeHighTiles = onToggleEmphasizeHighTiles
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileOuterGlowPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .soft:
            return .light
        case .radiant, .intense:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tile Boost: Disabled"
        }
        return snapshot.emphasizeHighTiles ? "High Tile Boost: On" : "High Tile Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile outer glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.emphasizeHighTiles {
            parts.append("Emphasized on high-value tiles")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Outer Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileOuterGlowStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleEmphasizeHighTiles?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenInDarkMode?() }) {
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
public struct TileOuterGlowPresetErrorBannerView: View {
    public let error: TileOuterGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: TileOuterGlowPresetError, onReset: (() -> Void)? = nil) {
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
