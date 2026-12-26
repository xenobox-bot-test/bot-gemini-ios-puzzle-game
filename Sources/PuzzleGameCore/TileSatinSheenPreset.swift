import Foundation

public enum TileSatinSheenStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case silky
    case luminous

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .silky:
            return "Silky"
        case .luminous:
            return "Luminous"
        }
    }

    public var sheenOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .subtle:
            return 0.08
        case .silky:
            return 0.18
        case .luminous:
            return 0.28
        }
    }
}

public struct TileSatinSheenPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileSatinSheenStyle
    public let boostOnHighTiles: Bool
    public let muteInReducedMotion: Bool

    public init(
        style: TileSatinSheenStyle = .subtle,
        boostOnHighTiles: Bool = true,
        muteInReducedMotion: Bool = true
    ) {
        self.style = style
        self.boostOnHighTiles = boostOnHighTiles
        self.muteInReducedMotion = muteInReducedMotion
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveSheenOpacity(tileValue: Int = 2, reduceMotion: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.sheenOpacity
        if boostOnHighTiles && tileValue >= 512 {
            value *= 1.2
        }
        if muteInReducedMotion && reduceMotion {
            value *= 0.5
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if boostOnHighTiles {
            suffixes.append("high-boost")
        }
        if muteInReducedMotion {
            suffixes.append("motion-mute")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileSatinSheenPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile satin sheen preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile satin sheen preset changes. Please try again."
        }
    }
}

public protocol TileSatinSheenPresetStore {
    func load() throws -> TileSatinSheenPresetSnapshot
    func save(_ snapshot: TileSatinSheenPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileSatinSheenPresetStore: TileSatinSheenPresetStore {
    private var snapshot: TileSatinSheenPresetSnapshot

    public init(initialSnapshot: TileSatinSheenPresetSnapshot = TileSatinSheenPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileSatinSheenPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileSatinSheenPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileSatinSheenPresetSnapshot()
    }
}

public final class UserDefaultsTileSatinSheenPresetStore: TileSatinSheenPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_satin_sheen_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileSatinSheenPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileSatinSheenPresetSnapshot()
        }
        do {
            return try decoder.decode(TileSatinSheenPresetSnapshot.self, from: data)
        } catch {
            throw TileSatinSheenPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileSatinSheenPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileSatinSheenPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileSatinSheenPresetController {
    private let store: TileSatinSheenPresetStore
    public private(set) var snapshot: TileSatinSheenPresetSnapshot
    public private(set) var lastError: TileSatinSheenPresetError?

    public init(store: TileSatinSheenPresetStore = InMemoryTileSatinSheenPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileSatinSheenPresetError {
            self.snapshot = TileSatinSheenPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileSatinSheenPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileSatinSheenStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileSatinSheenPresetSnapshot(
            style: style,
            boostOnHighTiles: snapshot.boostOnHighTiles,
            muteInReducedMotion: snapshot.muteInReducedMotion
        )
        return persist(next)
    }

    @discardableResult
    public func setBoostOnHighTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.boostOnHighTiles != enabled else {
            return false
        }
        let next = TileSatinSheenPresetSnapshot(
            style: snapshot.style,
            boostOnHighTiles: enabled,
            muteInReducedMotion: snapshot.muteInReducedMotion
        )
        return persist(next)
    }

    @discardableResult
    public func setMuteInReducedMotion(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.muteInReducedMotion != enabled else {
            return false
        }
        let next = TileSatinSheenPresetSnapshot(
            style: snapshot.style,
            boostOnHighTiles: snapshot.boostOnHighTiles,
            muteInReducedMotion: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileSatinSheenPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileSatinSheenPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileSatinSheenPresetError {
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

public enum TileSatinSheenPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileSatinSheenPresetCardView: View {
    public let snapshot: TileSatinSheenPresetSnapshot
    public let onSelectStyle: ((TileSatinSheenStyle) -> Void)?
    public let onToggleBoostOnHighTiles: (() -> Void)?
    public let onToggleMuteInReducedMotion: (() -> Void)?

    public init(
        snapshot: TileSatinSheenPresetSnapshot,
        onSelectStyle: ((TileSatinSheenStyle) -> Void)? = nil,
        onToggleBoostOnHighTiles: (() -> Void)? = nil,
        onToggleMuteInReducedMotion: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleBoostOnHighTiles = onToggleBoostOnHighTiles
        self.onToggleMuteInReducedMotion = onToggleMuteInReducedMotion
    }

    public var visualState: TileSatinSheenPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .subtle:
            return .light
        case .silky, .luminous:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tile Boost: Disabled"
        }
        return snapshot.boostOnHighTiles ? "High Tile Boost: On" : "High Tile Boost: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Motion Mute: Disabled"
        }
        return snapshot.muteInReducedMotion ? "Motion Mute: On" : "Motion Mute: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile satin sheen: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.boostOnHighTiles {
            parts.append("Boosted on high-value tiles")
        }
        if snapshot.muteInReducedMotion {
            parts.append("Muted when reduce motion is enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Satin Sheen")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileSatinSheenStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBoostOnHighTiles?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleMuteInReducedMotion?() }) {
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
public struct TileSatinSheenPresetErrorBannerView: View {
    public let error: TileSatinSheenPresetError
    public let onReset: (() -> Void)?

    public init(error: TileSatinSheenPresetError, onReset: (() -> Void)? = nil) {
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
