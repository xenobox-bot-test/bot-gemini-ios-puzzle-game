import Foundation

public enum TileSoftGlowStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case whisper
    case mellow
    case warm

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .whisper:
            return "Whisper"
        case .mellow:
            return "Mellow"
        case .warm:
            return "Warm"
        }
    }

    public var glowOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .whisper:
            return 0.05
        case .mellow:
            return 0.12
        case .warm:
            return 0.22
        }
    }
}

public struct TileSoftGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileSoftGlowStyle
    public let boostOnHighTile: Bool
    public let softenInNightMode: Bool

    public init(
        style: TileSoftGlowStyle = .whisper,
        boostOnHighTile: Bool = true,
        softenInNightMode: Bool = true
    ) {
        self.style = style
        self.boostOnHighTile = boostOnHighTile
        self.softenInNightMode = softenInNightMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveSoftGlowOpacity(isHighValueTile: Bool = false, isNightMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.glowOpacity
        if boostOnHighTile && isHighValueTile {
            value *= 1.25
        }
        if softenInNightMode && isNightMode {
            value *= 0.65
        }
        return min(1.0, max(0.0, value))
    }

    public var statusLabel: String {
        guard isEnabled else {
            return style.displayName
        }
        var suffixes: [String] = []
        if boostOnHighTile {
            suffixes.append("high-tile-boost")
        }
        if softenInNightMode {
            suffixes.append("night-soften")
        }
        guard !suffixes.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileSoftGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile soft glow preset data could not be loaded."
        case .saveFailed:
            return "Tile soft glow preset data could not be saved."
        }
    }
}

public protocol TileSoftGlowPresetStore {
    func load() throws -> TileSoftGlowPresetSnapshot
    func save(_ snapshot: TileSoftGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileSoftGlowPresetStore: TileSoftGlowPresetStore {
    private var snapshot: TileSoftGlowPresetSnapshot

    public init(initialSnapshot: TileSoftGlowPresetSnapshot = TileSoftGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileSoftGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileSoftGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileSoftGlowPresetSnapshot()
    }
}

public final class UserDefaultsTileSoftGlowPresetStore: TileSoftGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_soft_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileSoftGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileSoftGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(TileSoftGlowPresetSnapshot.self, from: data)
        } catch {
            throw TileSoftGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileSoftGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileSoftGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileSoftGlowPresetController {
    private let store: TileSoftGlowPresetStore
    public private(set) var snapshot: TileSoftGlowPresetSnapshot
    public private(set) var lastError: TileSoftGlowPresetError?

    public init(store: TileSoftGlowPresetStore = InMemoryTileSoftGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileSoftGlowPresetError {
            self.snapshot = TileSoftGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileSoftGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileSoftGlowStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileSoftGlowPresetSnapshot(
            style: style,
            boostOnHighTile: snapshot.boostOnHighTile,
            softenInNightMode: snapshot.softenInNightMode
        )
        return persist(next)
    }

    @discardableResult
    public func setBoostOnHighTile(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.boostOnHighTile != enabled else {
            return false
        }
        let next = TileSoftGlowPresetSnapshot(
            style: snapshot.style,
            boostOnHighTile: enabled,
            softenInNightMode: snapshot.softenInNightMode
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenInNightMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenInNightMode != enabled else {
            return false
        }
        let next = TileSoftGlowPresetSnapshot(
            style: snapshot.style,
            boostOnHighTile: snapshot.boostOnHighTile,
            softenInNightMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileSoftGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileSoftGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileSoftGlowPresetError {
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
public enum TileSoftGlowPresetVisualState: Equatable, Sendable {
    case off
    case gentle
    case luminous
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileSoftGlowPresetCardView: View {
    public let snapshot: TileSoftGlowPresetSnapshot
    public let onSelectStyle: ((TileSoftGlowStyle) -> Void)?
    public let onToggleBoostOnHighTile: (() -> Void)?
    public let onToggleSoftenInNightMode: (() -> Void)?

    public init(
        snapshot: TileSoftGlowPresetSnapshot,
        onSelectStyle: ((TileSoftGlowStyle) -> Void)? = nil,
        onToggleBoostOnHighTile: (() -> Void)? = nil,
        onToggleSoftenInNightMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleBoostOnHighTile = onToggleBoostOnHighTile
        self.onToggleSoftenInNightMode = onToggleSoftenInNightMode
    }

    public var visualState: TileSoftGlowPresetVisualState {
        guard snapshot.isEnabled else {
            return .off
        }
        if snapshot.style == .warm {
            return .luminous
        }
        return .gentle
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tile Boost: Disabled"
        }
        return snapshot.boostOnHighTile ? "High Tile Boost: On" : "High Tile Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Night Soften: Disabled"
        }
        return snapshot.softenInNightMode ? "Night Soften: On" : "Night Soften: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile soft glow: \(snapshot.statusLabel)"]
        if snapshot.isEnabled && snapshot.boostOnHighTile {
            parts.append("High tile boost enabled")
        }
        if snapshot.isEnabled && snapshot.softenInNightMode {
            parts.append("Night soften enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Soft Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileSoftGlowStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBoostOnHighTile?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenInNightMode?() }) {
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
public struct TileSoftGlowPresetErrorBannerView: View {
    public let error: TileSoftGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: TileSoftGlowPresetError, onReset: (() -> Void)? = nil) {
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
