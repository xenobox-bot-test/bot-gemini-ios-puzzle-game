import Foundation

public enum TileBorderGlowLevel: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case vibrant
    case radiant

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .vibrant:
            return "Vibrant"
        case .radiant:
            return "Radiant"
        }
    }

    public var blurRadius: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 3.0
        case .vibrant:
            return 6.0
        case .radiant:
            return 10.0
        }
    }
}

public struct TileBorderGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let level: TileBorderGlowLevel
    public let onlyHighValueTiles: Bool
    public let pulseOnMerge: Bool

    public init(
        level: TileBorderGlowLevel = .soft,
        onlyHighValueTiles: Bool = true,
        pulseOnMerge: Bool = false
    ) {
        self.level = level
        self.onlyHighValueTiles = onlyHighValueTiles
        self.pulseOnMerge = pulseOnMerge
    }

    public var isEnabled: Bool {
        level != .off
    }

    public func effectiveBlurRadius(isHighValueTile: Bool = true, isMerging: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if onlyHighValueTiles && !isHighValueTile {
            return 0.0
        }
        if pulseOnMerge && isMerging {
            return level.blurRadius * 1.4
        }
        return level.blurRadius
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if onlyHighValueTiles {
            suffixes.append("high-tiles-only")
        }
        if pulseOnMerge {
            suffixes.append("merge-pulse")
        }
        if suffixes.isEmpty {
            return level.displayName
        }
        return "\(level.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileBorderGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile border glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile border glow preset changes. Please try again."
        }
    }
}

public protocol TileBorderGlowPresetStore {
    func load() throws -> TileBorderGlowPresetSnapshot
    func save(_ snapshot: TileBorderGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileBorderGlowPresetStore: TileBorderGlowPresetStore {
    private var snapshot: TileBorderGlowPresetSnapshot

    public init(initialSnapshot: TileBorderGlowPresetSnapshot = TileBorderGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileBorderGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileBorderGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileBorderGlowPresetSnapshot()
    }
}

public final class UserDefaultsTileBorderGlowPresetStore: TileBorderGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_border_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileBorderGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileBorderGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(TileBorderGlowPresetSnapshot.self, from: data)
        } catch {
            throw TileBorderGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileBorderGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileBorderGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileBorderGlowPresetController {
    private let store: TileBorderGlowPresetStore
    public private(set) var snapshot: TileBorderGlowPresetSnapshot
    public private(set) var lastError: TileBorderGlowPresetError?

    public init(store: TileBorderGlowPresetStore = InMemoryTileBorderGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileBorderGlowPresetError {
            self.snapshot = TileBorderGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileBorderGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLevel(_ level: TileBorderGlowLevel) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.level != level else {
            return false
        }
        let next = TileBorderGlowPresetSnapshot(
            level: level,
            onlyHighValueTiles: snapshot.onlyHighValueTiles,
            pulseOnMerge: snapshot.pulseOnMerge
        )
        return persist(next)
    }

    @discardableResult
    public func setOnlyHighValueTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.onlyHighValueTiles != enabled else {
            return false
        }
        let next = TileBorderGlowPresetSnapshot(
            level: snapshot.level,
            onlyHighValueTiles: enabled,
            pulseOnMerge: snapshot.pulseOnMerge
        )
        return persist(next)
    }

    @discardableResult
    public func setPulseOnMerge(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.pulseOnMerge != enabled else {
            return false
        }
        let next = TileBorderGlowPresetSnapshot(
            level: snapshot.level,
            onlyHighValueTiles: snapshot.onlyHighValueTiles,
            pulseOnMerge: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileBorderGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileBorderGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileBorderGlowPresetError {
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

public enum TileBorderGlowPresetVisualState: Equatable, Sendable {
    case inactive
    case subtle
    case luminous
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileBorderGlowPresetCardView: View {
    public let snapshot: TileBorderGlowPresetSnapshot
    public let onSelectLevel: ((TileBorderGlowLevel) -> Void)?
    public let onToggleOnlyHighValueTiles: (() -> Void)?
    public let onTogglePulseOnMerge: (() -> Void)?

    public init(
        snapshot: TileBorderGlowPresetSnapshot,
        onSelectLevel: ((TileBorderGlowLevel) -> Void)? = nil,
        onToggleOnlyHighValueTiles: (() -> Void)? = nil,
        onTogglePulseOnMerge: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLevel = onSelectLevel
        self.onToggleOnlyHighValueTiles = onToggleOnlyHighValueTiles
        self.onTogglePulseOnMerge = onTogglePulseOnMerge
    }

    public var visualState: TileBorderGlowPresetVisualState {
        switch snapshot.level {
        case .off:
            return .inactive
        case .soft:
            return .subtle
        case .vibrant, .radiant:
            return .luminous
        }
    }

    public var highValueOnlyButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tiles Only: Disabled"
        }
        return snapshot.onlyHighValueTiles ? "High Tiles Only: On" : "High Tiles Only: Off"
    }

    public var mergePulseButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Merge Pulse: Disabled"
        }
        return snapshot.pulseOnMerge ? "Merge Pulse: On" : "Merge Pulse: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile border glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.onlyHighValueTiles {
            parts.append("Applied to high-value tiles only")
        }
        if snapshot.pulseOnMerge {
            parts.append("Pulses on merge")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Border Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileBorderGlowLevel.allCases, id: \.self) { level in
                    Button(action: { onSelectLevel?(level) }) {
                        Text(level.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleOnlyHighValueTiles?() }) {
                    Text(highValueOnlyButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onTogglePulseOnMerge?() }) {
                    Text(mergePulseButtonLabel)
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
public struct TileBorderGlowPresetErrorBannerView: View {
    public let error: TileBorderGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: TileBorderGlowPresetError, onReset: (() -> Void)? = nil) {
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
