import Foundation

public enum TileFrostTintStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case mist
    case frosted
    case glazed

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .mist:
            return "Mist"
        case .frosted:
            return "Frosted"
        case .glazed:
            return "Glazed"
        }
    }

    public var frostOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .mist:
            return 0.12
        case .frosted:
            return 0.24
        case .glazed:
            return 0.38
        }
    }
}

public struct TileFrostTintPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileFrostTintStyle
    public let emphasizeHighTiles: Bool
    public let softenInDarkMode: Bool

    public init(
        style: TileFrostTintStyle = .mist,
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

    public func effectiveFrostOpacity(tileValue: Int = 2, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.frostOpacity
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

public enum TileFrostTintPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile frost tint preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile frost tint preset changes. Please try again."
        }
    }
}

public protocol TileFrostTintPresetStore {
    func load() throws -> TileFrostTintPresetSnapshot
    func save(_ snapshot: TileFrostTintPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileFrostTintPresetStore: TileFrostTintPresetStore {
    private var snapshot: TileFrostTintPresetSnapshot

    public init(initialSnapshot: TileFrostTintPresetSnapshot = TileFrostTintPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileFrostTintPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileFrostTintPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileFrostTintPresetSnapshot()
    }
}

public final class UserDefaultsTileFrostTintPresetStore: TileFrostTintPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_frost_tint_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileFrostTintPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileFrostTintPresetSnapshot()
        }
        do {
            return try decoder.decode(TileFrostTintPresetSnapshot.self, from: data)
        } catch {
            throw TileFrostTintPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileFrostTintPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileFrostTintPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileFrostTintPresetController {
    private let store: TileFrostTintPresetStore
    public private(set) var snapshot: TileFrostTintPresetSnapshot
    public private(set) var lastError: TileFrostTintPresetError?

    public init(store: TileFrostTintPresetStore = InMemoryTileFrostTintPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileFrostTintPresetError {
            self.snapshot = TileFrostTintPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileFrostTintPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileFrostTintStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileFrostTintPresetSnapshot(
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
        let next = TileFrostTintPresetSnapshot(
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
        let next = TileFrostTintPresetSnapshot(
            style: snapshot.style,
            emphasizeHighTiles: snapshot.emphasizeHighTiles,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileFrostTintPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileFrostTintPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileFrostTintPresetError {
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

public enum TileFrostTintPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileFrostTintPresetCardView: View {
    public let snapshot: TileFrostTintPresetSnapshot
    public let onSelectStyle: ((TileFrostTintStyle) -> Void)?
    public let onToggleEmphasizeHighTiles: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileFrostTintPresetSnapshot,
        onSelectStyle: ((TileFrostTintStyle) -> Void)? = nil,
        onToggleEmphasizeHighTiles: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleEmphasizeHighTiles = onToggleEmphasizeHighTiles
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileFrostTintPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .mist:
            return .light
        case .frosted, .glazed:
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
        var parts = ["Tile frost tint: \(snapshot.statusLabel)"]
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
                Text("Tile Frost Tint")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileFrostTintStyle.allCases, id: \.self) { style in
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
public struct TileFrostTintPresetErrorBannerView: View {
    public let error: TileFrostTintPresetError
    public let onReset: (() -> Void)?

    public init(error: TileFrostTintPresetError, onReset: (() -> Void)? = nil) {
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
