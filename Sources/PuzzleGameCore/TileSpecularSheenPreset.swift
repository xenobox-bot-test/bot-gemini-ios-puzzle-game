import Foundation

public enum TileSpecularSheenStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case satin
    case glossy
    case mirror

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .satin:
            return "Satin"
        case .glossy:
            return "Glossy"
        case .mirror:
            return "Mirror"
        }
    }

    public var highlightOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .satin:
            return 0.12
        case .glossy:
            return 0.24
        case .mirror:
            return 0.38
        }
    }
}

public struct TileSpecularSheenPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileSpecularSheenStyle
    public let followTileValue: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileSpecularSheenStyle = .satin,
        followTileValue: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.followTileValue = followTileValue
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveOpacity(tileValue: Int = 2, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.highlightOpacity
        if followTileValue && tileValue >= 512 {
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
        if followTileValue {
            suffixes.append("scaled")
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

public enum TileSpecularSheenPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile specular sheen preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile specular sheen preset changes. Please try again."
        }
    }
}

public protocol TileSpecularSheenPresetStore {
    func load() throws -> TileSpecularSheenPresetSnapshot
    func save(_ snapshot: TileSpecularSheenPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileSpecularSheenPresetStore: TileSpecularSheenPresetStore {
    private var snapshot: TileSpecularSheenPresetSnapshot

    public init(initialSnapshot: TileSpecularSheenPresetSnapshot = TileSpecularSheenPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileSpecularSheenPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileSpecularSheenPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileSpecularSheenPresetSnapshot()
    }
}

public final class UserDefaultsTileSpecularSheenPresetStore: TileSpecularSheenPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_specular_sheen_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileSpecularSheenPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileSpecularSheenPresetSnapshot()
        }
        do {
            return try decoder.decode(TileSpecularSheenPresetSnapshot.self, from: data)
        } catch {
            throw TileSpecularSheenPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileSpecularSheenPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileSpecularSheenPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileSpecularSheenPresetController {
    private let store: TileSpecularSheenPresetStore
    public private(set) var snapshot: TileSpecularSheenPresetSnapshot
    public private(set) var lastError: TileSpecularSheenPresetError?

    public init(store: TileSpecularSheenPresetStore = InMemoryTileSpecularSheenPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileSpecularSheenPresetError {
            self.snapshot = TileSpecularSheenPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileSpecularSheenPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileSpecularSheenStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileSpecularSheenPresetSnapshot(
            style: style,
            followTileValue: snapshot.followTileValue,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setFollowTileValue(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.followTileValue != enabled else {
            return false
        }
        let next = TileSpecularSheenPresetSnapshot(
            style: snapshot.style,
            followTileValue: enabled,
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
        let next = TileSpecularSheenPresetSnapshot(
            style: snapshot.style,
            followTileValue: snapshot.followTileValue,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileSpecularSheenPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileSpecularSheenPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileSpecularSheenPresetError {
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

public enum TileSpecularSheenPresetVisualState: Equatable, Sendable {
    case off
    case soft
    case reflective
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileSpecularSheenPresetCardView: View {
    public let snapshot: TileSpecularSheenPresetSnapshot
    public let onSelectStyle: ((TileSpecularSheenStyle) -> Void)?
    public let onToggleFollowTileValue: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileSpecularSheenPresetSnapshot,
        onSelectStyle: ((TileSpecularSheenStyle) -> Void)? = nil,
        onToggleFollowTileValue: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleFollowTileValue = onToggleFollowTileValue
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileSpecularSheenPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .satin:
            return .soft
        case .glossy, .mirror:
            return .reflective
        }
    }

    public var followValueButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Value Scale: Disabled"
        }
        return snapshot.followTileValue ? "Value Scale: On" : "Value Scale: Off"
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile specular sheen: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.followTileValue {
            parts.append("Scaled for high-value tiles")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Specular Sheen")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileSpecularSheenStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleFollowTileValue?() }) {
                    Text(followValueButtonLabel)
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
public struct TileSpecularSheenPresetErrorBannerView: View {
    public let error: TileSpecularSheenPresetError
    public let onReset: (() -> Void)?

    public init(error: TileSpecularSheenPresetError, onReset: (() -> Void)? = nil) {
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
