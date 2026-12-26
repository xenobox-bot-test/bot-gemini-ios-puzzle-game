import Foundation

public enum TileEdgeTintStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case whisper
    case cool
    case warm

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .whisper:
            return "Whisper"
        case .cool:
            return "Cool"
        case .warm:
            return "Warm"
        }
    }

    public var tintOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .whisper:
            return 0.05
        case .cool:
            return 0.12
        case .warm:
            return 0.22
        }
    }
}

public struct TileEdgeTintPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileEdgeTintStyle
    public let softenInDarkMode: Bool
    public let matchAccentColor: Bool

    public init(
        style: TileEdgeTintStyle = .whisper,
        softenInDarkMode: Bool = true,
        matchAccentColor: Bool = true
    ) {
        self.style = style
        self.softenInDarkMode = softenInDarkMode
        self.matchAccentColor = matchAccentColor
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveEdgeTintOpacity(isDarkMode: Bool = false, hasAccent: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.tintOpacity
        if softenInDarkMode && isDarkMode {
            value *= 0.65
        }
        if matchAccentColor && hasAccent {
            value *= 1.15
        }
        return min(1.0, max(0.0, value))
    }

    public var statusLabel: String {
        guard isEnabled else {
            return style.displayName
        }
        var suffixes: [String] = []
        if softenInDarkMode {
            suffixes.append("dark-soften")
        }
        if matchAccentColor {
            suffixes.append("accent-match")
        }
        guard !suffixes.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileEdgeTintPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile edge tint preset data could not be loaded."
        case .saveFailed:
            return "Tile edge tint preset data could not be saved."
        }
    }
}

public protocol TileEdgeTintPresetStore {
    func load() throws -> TileEdgeTintPresetSnapshot
    func save(_ snapshot: TileEdgeTintPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileEdgeTintPresetStore: TileEdgeTintPresetStore {
    private var snapshot: TileEdgeTintPresetSnapshot

    public init(initialSnapshot: TileEdgeTintPresetSnapshot = TileEdgeTintPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileEdgeTintPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileEdgeTintPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileEdgeTintPresetSnapshot()
    }
}

public final class UserDefaultsTileEdgeTintPresetStore: TileEdgeTintPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_edge_tint_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileEdgeTintPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileEdgeTintPresetSnapshot()
        }
        do {
            return try decoder.decode(TileEdgeTintPresetSnapshot.self, from: data)
        } catch {
            throw TileEdgeTintPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileEdgeTintPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileEdgeTintPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileEdgeTintPresetController {
    private let store: TileEdgeTintPresetStore
    public private(set) var snapshot: TileEdgeTintPresetSnapshot
    public private(set) var lastError: TileEdgeTintPresetError?

    public init(store: TileEdgeTintPresetStore = InMemoryTileEdgeTintPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileEdgeTintPresetError {
            self.snapshot = TileEdgeTintPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileEdgeTintPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileEdgeTintStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileEdgeTintPresetSnapshot(
            style: style,
            softenInDarkMode: snapshot.softenInDarkMode,
            matchAccentColor: snapshot.matchAccentColor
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
        let next = TileEdgeTintPresetSnapshot(
            style: snapshot.style,
            softenInDarkMode: enabled,
            matchAccentColor: snapshot.matchAccentColor
        )
        return persist(next)
    }

    @discardableResult
    public func setMatchAccentColor(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.matchAccentColor != enabled else {
            return false
        }
        let next = TileEdgeTintPresetSnapshot(
            style: snapshot.style,
            softenInDarkMode: snapshot.softenInDarkMode,
            matchAccentColor: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileEdgeTintPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileEdgeTintPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileEdgeTintPresetError {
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
public enum TileEdgeTintPresetVisualState: Equatable, Sendable {
    case off
    case light
    case warm
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileEdgeTintPresetCardView: View {
    public let snapshot: TileEdgeTintPresetSnapshot
    public let onSelectStyle: ((TileEdgeTintStyle) -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?
    public let onToggleMatchAccentColor: (() -> Void)?

    public init(
        snapshot: TileEdgeTintPresetSnapshot,
        onSelectStyle: ((TileEdgeTintStyle) -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil,
        onToggleMatchAccentColor: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
        self.onToggleMatchAccentColor = onToggleMatchAccentColor
    }

    public var visualState: TileEdgeTintPresetVisualState {
        guard snapshot.isEnabled else {
            return .off
        }
        if snapshot.style == .warm {
            return .warm
        }
        return .light
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soften: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soften: On" : "Dark Soften: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Accent Match: Disabled"
        }
        return snapshot.matchAccentColor ? "Accent Match: On" : "Accent Match: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile edge tint: \(snapshot.statusLabel)"]
        if snapshot.isEnabled && snapshot.softenInDarkMode {
            parts.append("Dark soften enabled")
        }
        if snapshot.isEnabled && snapshot.matchAccentColor {
            parts.append("Accent match enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Edge Tint")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileEdgeTintStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleMatchAccentColor?() }) {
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
public struct TileEdgeTintPresetErrorBannerView: View {
    public let error: TileEdgeTintPresetError
    public let onReset: (() -> Void)?

    public init(error: TileEdgeTintPresetError, onReset: (() -> Void)? = nil) {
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
