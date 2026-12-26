import Foundation

public enum TileRightTintStyle: String, Codable, Equatable, Sendable, CaseIterable {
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

public struct TileRightTintPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileRightTintStyle
    public let softenInDarkMode: Bool
    public let matchAccentColor: Bool

    public init(
        style: TileRightTintStyle = .whisper,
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

    public func effectiveRightTintOpacity(isDarkMode: Bool = false, hasAccent: Bool = false) -> Double {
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

public enum TileRightTintPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile right tint preset data could not be loaded."
        case .saveFailed:
            return "Tile right tint preset data could not be saved."
        }
    }
}

public protocol TileRightTintPresetStore {
    func load() throws -> TileRightTintPresetSnapshot
    func save(_ snapshot: TileRightTintPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileRightTintPresetStore: TileRightTintPresetStore {
    private var snapshot: TileRightTintPresetSnapshot

    public init(initialSnapshot: TileRightTintPresetSnapshot = TileRightTintPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileRightTintPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileRightTintPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileRightTintPresetSnapshot()
    }
}

public final class UserDefaultsTileRightTintPresetStore: TileRightTintPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_right_tint_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileRightTintPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileRightTintPresetSnapshot()
        }
        do {
            return try decoder.decode(TileRightTintPresetSnapshot.self, from: data)
        } catch {
            throw TileRightTintPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileRightTintPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileRightTintPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileRightTintPresetController {
    private let store: TileRightTintPresetStore
    public private(set) var snapshot: TileRightTintPresetSnapshot
    public private(set) var lastError: TileRightTintPresetError?

    public init(store: TileRightTintPresetStore = InMemoryTileRightTintPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileRightTintPresetError {
            self.snapshot = TileRightTintPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileRightTintPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileRightTintStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileRightTintPresetSnapshot(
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
        let next = TileRightTintPresetSnapshot(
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
        let next = TileRightTintPresetSnapshot(
            style: snapshot.style,
            softenInDarkMode: snapshot.softenInDarkMode,
            matchAccentColor: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileRightTintPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileRightTintPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileRightTintPresetError {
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
public enum TileRightTintPresetVisualState: Equatable, Sendable {
    case off
    case light
    case warm
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileRightTintPresetCardView: View {
    public let snapshot: TileRightTintPresetSnapshot
    public let onSelectStyle: ((TileRightTintStyle) -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?
    public let onToggleMatchAccentColor: (() -> Void)?

    public init(
        snapshot: TileRightTintPresetSnapshot,
        onSelectStyle: ((TileRightTintStyle) -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil,
        onToggleMatchAccentColor: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
        self.onToggleMatchAccentColor = onToggleMatchAccentColor
    }

    public var visualState: TileRightTintPresetVisualState {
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
        var parts = ["Tile right tint: \(snapshot.statusLabel)"]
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
                Text("Tile Right Tint")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileRightTintStyle.allCases, id: \.self) { style in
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
public struct TileRightTintPresetErrorBannerView: View {
    public let error: TileRightTintPresetError
    public let onReset: (() -> Void)?

    public init(error: TileRightTintPresetError, onReset: (() -> Void)? = nil) {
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
