import Foundation

public enum TileInnerGlowStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case warm
    case vivid

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .warm:
            return "Warm"
        case .vivid:
            return "Vivid"
        }
    }

    public var innerGlowOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 0.1
        case .warm:
            return 0.2
        case .vivid:
            return 0.32
        }
    }
}

public struct TileInnerGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileInnerGlowStyle
    public let boostOnMergeChain: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileInnerGlowStyle = .soft,
        boostOnMergeChain: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.boostOnMergeChain = boostOnMergeChain
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveInnerGlowOpacity(inMergeChain: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.innerGlowOpacity
        if boostOnMergeChain && inMergeChain {
            value *= 1.2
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
        if boostOnMergeChain {
            suffixes.append("chain-boost")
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

public enum TileInnerGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile inner glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile inner glow preset changes. Please try again."
        }
    }
}

public protocol TileInnerGlowPresetStore {
    func load() throws -> TileInnerGlowPresetSnapshot
    func save(_ snapshot: TileInnerGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileInnerGlowPresetStore: TileInnerGlowPresetStore {
    private var snapshot: TileInnerGlowPresetSnapshot

    public init(initialSnapshot: TileInnerGlowPresetSnapshot = TileInnerGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileInnerGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileInnerGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileInnerGlowPresetSnapshot()
    }
}

public final class UserDefaultsTileInnerGlowPresetStore: TileInnerGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_inner_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileInnerGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileInnerGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(TileInnerGlowPresetSnapshot.self, from: data)
        } catch {
            throw TileInnerGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileInnerGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileInnerGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileInnerGlowPresetController {
    private let store: TileInnerGlowPresetStore
    public private(set) var snapshot: TileInnerGlowPresetSnapshot
    public private(set) var lastError: TileInnerGlowPresetError?

    public init(store: TileInnerGlowPresetStore = InMemoryTileInnerGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileInnerGlowPresetError {
            self.snapshot = TileInnerGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileInnerGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileInnerGlowStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileInnerGlowPresetSnapshot(
            style: style,
            boostOnMergeChain: snapshot.boostOnMergeChain,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setBoostOnMergeChain(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.boostOnMergeChain != enabled else {
            return false
        }
        let next = TileInnerGlowPresetSnapshot(
            style: snapshot.style,
            boostOnMergeChain: enabled,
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
        let next = TileInnerGlowPresetSnapshot(
            style: snapshot.style,
            boostOnMergeChain: snapshot.boostOnMergeChain,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileInnerGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileInnerGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileInnerGlowPresetError {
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

public enum TileInnerGlowPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileInnerGlowPresetCardView: View {
    public let snapshot: TileInnerGlowPresetSnapshot
    public let onSelectStyle: ((TileInnerGlowStyle) -> Void)?
    public let onToggleBoostOnMergeChain: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileInnerGlowPresetSnapshot,
        onSelectStyle: ((TileInnerGlowStyle) -> Void)? = nil,
        onToggleBoostOnMergeChain: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleBoostOnMergeChain = onToggleBoostOnMergeChain
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileInnerGlowPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .soft:
            return .light
        case .warm, .vivid:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Chain Boost: Disabled"
        }
        return snapshot.boostOnMergeChain ? "Chain Boost: On" : "Chain Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile inner glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.boostOnMergeChain {
            parts.append("Boosted during merge chains")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Inner Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileInnerGlowStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBoostOnMergeChain?() }) {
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
public struct TileInnerGlowPresetErrorBannerView: View {
    public let error: TileInnerGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: TileInnerGlowPresetError, onReset: (() -> Void)? = nil) {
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
