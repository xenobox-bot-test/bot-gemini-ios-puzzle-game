import Foundation

public enum TileSurfaceHaloStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case soft
    case bright

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .soft:
            return "Soft"
        case .bright:
            return "Bright"
        }
    }

    public var haloOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .subtle:
            return 0.06
        case .soft:
            return 0.14
        case .bright:
            return 0.24
        }
    }
}

public struct TileSurfaceHaloPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileSurfaceHaloStyle
    public let amplifyOnMerge: Bool
    public let softenInReducedMotion: Bool

    public init(
        style: TileSurfaceHaloStyle = .subtle,
        amplifyOnMerge: Bool = true,
        softenInReducedMotion: Bool = true
    ) {
        self.style = style
        self.amplifyOnMerge = amplifyOnMerge
        self.softenInReducedMotion = softenInReducedMotion
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveSurfaceHaloOpacity(isMergedTile: Bool = false, reduceMotion: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.haloOpacity
        if amplifyOnMerge && isMergedTile {
            value *= 1.25
        }
        if softenInReducedMotion && reduceMotion {
            value *= 0.6
        }
        return min(1.0, max(0.0, value))
    }

    public var statusLabel: String {
        guard isEnabled else {
            return style.displayName
        }
        var suffixes: [String] = []
        if amplifyOnMerge {
            suffixes.append("merge-amplify")
        }
        if softenInReducedMotion {
            suffixes.append("motion-soften")
        }
        guard !suffixes.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileSurfaceHaloPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile surface halo preset data could not be loaded."
        case .saveFailed:
            return "Tile surface halo preset data could not be saved."
        }
    }
}

public protocol TileSurfaceHaloPresetStore {
    func load() throws -> TileSurfaceHaloPresetSnapshot
    func save(_ snapshot: TileSurfaceHaloPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileSurfaceHaloPresetStore: TileSurfaceHaloPresetStore {
    private var snapshot: TileSurfaceHaloPresetSnapshot

    public init(initialSnapshot: TileSurfaceHaloPresetSnapshot = TileSurfaceHaloPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileSurfaceHaloPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileSurfaceHaloPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileSurfaceHaloPresetSnapshot()
    }
}

public final class UserDefaultsTileSurfaceHaloPresetStore: TileSurfaceHaloPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_surface_halo_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileSurfaceHaloPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileSurfaceHaloPresetSnapshot()
        }
        do {
            return try decoder.decode(TileSurfaceHaloPresetSnapshot.self, from: data)
        } catch {
            throw TileSurfaceHaloPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileSurfaceHaloPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileSurfaceHaloPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileSurfaceHaloPresetController {
    private let store: TileSurfaceHaloPresetStore
    public private(set) var snapshot: TileSurfaceHaloPresetSnapshot
    public private(set) var lastError: TileSurfaceHaloPresetError?

    public init(store: TileSurfaceHaloPresetStore = InMemoryTileSurfaceHaloPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileSurfaceHaloPresetError {
            self.snapshot = TileSurfaceHaloPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileSurfaceHaloPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileSurfaceHaloStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileSurfaceHaloPresetSnapshot(
            style: style,
            amplifyOnMerge: snapshot.amplifyOnMerge,
            softenInReducedMotion: snapshot.softenInReducedMotion
        )
        return persist(next)
    }

    @discardableResult
    public func setAmplifyOnMerge(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.amplifyOnMerge != enabled else {
            return false
        }
        let next = TileSurfaceHaloPresetSnapshot(
            style: snapshot.style,
            amplifyOnMerge: enabled,
            softenInReducedMotion: snapshot.softenInReducedMotion
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenInReducedMotion(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenInReducedMotion != enabled else {
            return false
        }
        let next = TileSurfaceHaloPresetSnapshot(
            style: snapshot.style,
            amplifyOnMerge: snapshot.amplifyOnMerge,
            softenInReducedMotion: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileSurfaceHaloPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileSurfaceHaloPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileSurfaceHaloPresetError {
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
public enum TileSurfaceHaloPresetVisualState: Equatable, Sendable {
    case off
    case gentle
    case radiant
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileSurfaceHaloPresetCardView: View {
    public let snapshot: TileSurfaceHaloPresetSnapshot
    public let onSelectStyle: ((TileSurfaceHaloStyle) -> Void)?
    public let onToggleAmplifyOnMerge: (() -> Void)?
    public let onToggleSoftenInReducedMotion: (() -> Void)?

    public init(
        snapshot: TileSurfaceHaloPresetSnapshot,
        onSelectStyle: ((TileSurfaceHaloStyle) -> Void)? = nil,
        onToggleAmplifyOnMerge: (() -> Void)? = nil,
        onToggleSoftenInReducedMotion: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleAmplifyOnMerge = onToggleAmplifyOnMerge
        self.onToggleSoftenInReducedMotion = onToggleSoftenInReducedMotion
    }

    public var visualState: TileSurfaceHaloPresetVisualState {
        guard snapshot.isEnabled else {
            return .off
        }
        if snapshot.style == .bright {
            return .radiant
        }
        return .gentle
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Merge Amplify: Disabled"
        }
        return snapshot.amplifyOnMerge ? "Merge Amplify: On" : "Merge Amplify: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Motion Soften: Disabled"
        }
        return snapshot.softenInReducedMotion ? "Motion Soften: On" : "Motion Soften: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile surface halo: \(snapshot.statusLabel)"]
        if snapshot.isEnabled && snapshot.amplifyOnMerge {
            parts.append("Merge amplify enabled")
        }
        if snapshot.isEnabled && snapshot.softenInReducedMotion {
            parts.append("Motion soften enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Surface Halo")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileSurfaceHaloStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleAmplifyOnMerge?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenInReducedMotion?() }) {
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
public struct TileSurfaceHaloPresetErrorBannerView: View {
    public let error: TileSurfaceHaloPresetError
    public let onReset: (() -> Void)?

    public init(error: TileSurfaceHaloPresetError, onReset: (() -> Void)? = nil) {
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
