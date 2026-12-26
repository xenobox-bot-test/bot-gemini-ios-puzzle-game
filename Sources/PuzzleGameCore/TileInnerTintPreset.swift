import Foundation

public enum TileInnerTintStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case whisper
    case cool
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .whisper:
            return "Whisper"
        case .cool:
            return "Cool"
        case .deep:
            return "Deep"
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
        case .deep:
            return 0.22
        }
    }
}

public struct TileInnerTintPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileInnerTintStyle
    public let boostOnMerge: Bool
    public let softenInLightMode: Bool

    public init(
        style: TileInnerTintStyle = .whisper,
        boostOnMerge: Bool = true,
        softenInLightMode: Bool = true
    ) {
        self.style = style
        self.boostOnMerge = boostOnMerge
        self.softenInLightMode = softenInLightMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveInnerTintOpacity(isMergedTile: Bool = false, isLightMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.tintOpacity
        if boostOnMerge && isMergedTile {
            value *= 1.25
        }
        if softenInLightMode && isLightMode {
            value *= 0.65
        }
        return min(1.0, max(0.0, value))
    }

    public var statusLabel: String {
        guard isEnabled else {
            return style.displayName
        }
        var suffixes: [String] = []
        if boostOnMerge {
            suffixes.append("merge-boost")
        }
        if softenInLightMode {
            suffixes.append("light-soften")
        }
        guard !suffixes.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileInnerTintPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile inner tint preset data could not be loaded."
        case .saveFailed:
            return "Tile inner tint preset data could not be saved."
        }
    }
}

public protocol TileInnerTintPresetStore {
    func load() throws -> TileInnerTintPresetSnapshot
    func save(_ snapshot: TileInnerTintPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileInnerTintPresetStore: TileInnerTintPresetStore {
    private var snapshot: TileInnerTintPresetSnapshot

    public init(initialSnapshot: TileInnerTintPresetSnapshot = TileInnerTintPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileInnerTintPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileInnerTintPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileInnerTintPresetSnapshot()
    }
}

public final class UserDefaultsTileInnerTintPresetStore: TileInnerTintPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_inner_tint_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileInnerTintPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileInnerTintPresetSnapshot()
        }
        do {
            return try decoder.decode(TileInnerTintPresetSnapshot.self, from: data)
        } catch {
            throw TileInnerTintPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileInnerTintPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileInnerTintPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileInnerTintPresetController {
    private let store: TileInnerTintPresetStore
    public private(set) var snapshot: TileInnerTintPresetSnapshot
    public private(set) var lastError: TileInnerTintPresetError?

    public init(store: TileInnerTintPresetStore = InMemoryTileInnerTintPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileInnerTintPresetError {
            self.snapshot = TileInnerTintPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileInnerTintPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileInnerTintStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileInnerTintPresetSnapshot(
            style: style,
            boostOnMerge: snapshot.boostOnMerge,
            softenInLightMode: snapshot.softenInLightMode
        )
        return persist(next)
    }

    @discardableResult
    public func setBoostOnMerge(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.boostOnMerge != enabled else {
            return false
        }
        let next = TileInnerTintPresetSnapshot(
            style: snapshot.style,
            boostOnMerge: enabled,
            softenInLightMode: snapshot.softenInLightMode
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenInLightMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenInLightMode != enabled else {
            return false
        }
        let next = TileInnerTintPresetSnapshot(
            style: snapshot.style,
            boostOnMerge: snapshot.boostOnMerge,
            softenInLightMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileInnerTintPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileInnerTintPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileInnerTintPresetError {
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
public enum TileInnerTintPresetVisualState: Equatable, Sendable {
    case off
    case light
    case rich
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileInnerTintPresetCardView: View {
    public let snapshot: TileInnerTintPresetSnapshot
    public let onSelectStyle: ((TileInnerTintStyle) -> Void)?
    public let onToggleBoostOnMerge: (() -> Void)?
    public let onToggleSoftenInLightMode: (() -> Void)?

    public init(
        snapshot: TileInnerTintPresetSnapshot,
        onSelectStyle: ((TileInnerTintStyle) -> Void)? = nil,
        onToggleBoostOnMerge: (() -> Void)? = nil,
        onToggleSoftenInLightMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleBoostOnMerge = onToggleBoostOnMerge
        self.onToggleSoftenInLightMode = onToggleSoftenInLightMode
    }

    public var visualState: TileInnerTintPresetVisualState {
        guard snapshot.isEnabled else {
            return .off
        }
        if snapshot.style == .deep {
            return .rich
        }
        return .light
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Merge Boost: Disabled"
        }
        return snapshot.boostOnMerge ? "Merge Boost: On" : "Merge Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Light Soften: Disabled"
        }
        return snapshot.softenInLightMode ? "Light Soften: On" : "Light Soften: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile inner tint: \(snapshot.statusLabel)"]
        if snapshot.isEnabled && snapshot.boostOnMerge {
            parts.append("Merge boost enabled")
        }
        if snapshot.isEnabled && snapshot.softenInLightMode {
            parts.append("Light soften enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Inner Tint")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileInnerTintStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBoostOnMerge?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenInLightMode?() }) {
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
public struct TileInnerTintPresetErrorBannerView: View {
    public let error: TileInnerTintPresetError
    public let onReset: (() -> Void)?

    public init(error: TileInnerTintPresetError, onReset: (() -> Void)? = nil) {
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
