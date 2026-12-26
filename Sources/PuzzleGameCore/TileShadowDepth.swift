import Foundation

public enum TileShadowLevel: String, Codable, Equatable, Sendable, CaseIterable {
    case flat
    case subtle
    case medium
    case deep

    public var displayName: String {
        switch self {
        case .flat:
            return "Flat"
        case .subtle:
            return "Subtle"
        case .medium:
            return "Medium"
        case .deep:
            return "Deep"
        }
    }

    public var radiusPoints: Double {
        switch self {
        case .flat:
            return 0.0
        case .subtle:
            return 2.0
        case .medium:
            return 5.0
        case .deep:
            return 10.0
        }
    }
}

public struct TileShadowDepthSnapshot: Codable, Equatable, Sendable {
    public let level: TileShadowLevel
    public let boostHighValueTiles: Bool
    public let softenInDarkMode: Bool

    public init(
        level: TileShadowLevel = .subtle,
        boostHighValueTiles: Bool = true,
        softenInDarkMode: Bool = false
    ) {
        self.level = level
        self.boostHighValueTiles = boostHighValueTiles
        self.softenInDarkMode = softenInDarkMode
    }

    public var hasShadow: Bool {
        level != .flat
    }

    public func effectiveRadiusPoints(forTileValue value: Int, isDarkMode: Bool = false) -> Double {
        guard hasShadow else {
            return 0.0
        }
        var radius = level.radiusPoints
        if boostHighValueTiles && value >= 512 {
            radius *= 1.5
        }
        if softenInDarkMode && isDarkMode {
            radius *= 0.6
        }
        return radius
    }

    public var statusLabel: String {
        guard hasShadow else {
            return "Flat"
        }
        var flags: [String] = []
        if boostHighValueTiles {
            flags.append("boost")
        }
        if softenInDarkMode {
            flags.append("dark-soft")
        }
        guard !flags.isEmpty else {
            return level.displayName
        }
        return "\(level.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum TileShadowDepthError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile shadow depth settings could not be loaded."
        case .saveFailed:
            return "Tile shadow depth settings could not be saved."
        }
    }
}

public protocol TileShadowDepthStore {
    func load() throws -> TileShadowDepthSnapshot
    func save(_ snapshot: TileShadowDepthSnapshot) throws
    func clear()
}

public final class InMemoryTileShadowDepthStore: TileShadowDepthStore {
    private var snapshot: TileShadowDepthSnapshot

    public init(initialSnapshot: TileShadowDepthSnapshot = TileShadowDepthSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileShadowDepthSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileShadowDepthSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileShadowDepthSnapshot()
    }
}

public final class UserDefaultsTileShadowDepthStore: TileShadowDepthStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_shadow_depth.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileShadowDepthSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileShadowDepthSnapshot()
        }
        do {
            return try decoder.decode(TileShadowDepthSnapshot.self, from: data)
        } catch {
            throw TileShadowDepthError.corruptedData
        }
    }

    public func save(_ snapshot: TileShadowDepthSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileShadowDepthError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileShadowDepthController {
    private let store: TileShadowDepthStore
    public private(set) var snapshot: TileShadowDepthSnapshot
    public private(set) var lastError: TileShadowDepthError?

    public init(store: TileShadowDepthStore = InMemoryTileShadowDepthStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileShadowDepthError {
            self.snapshot = TileShadowDepthSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileShadowDepthSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLevel(_ level: TileShadowLevel) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.level != level else {
            return false
        }
        return persist(TileShadowDepthSnapshot(
            level: level,
            boostHighValueTiles: snapshot.boostHighValueTiles,
            softenInDarkMode: snapshot.softenInDarkMode
        ))
    }

    @discardableResult
    public func setBoostHighValueTiles(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.boostHighValueTiles != enabled else {
            return false
        }
        return persist(TileShadowDepthSnapshot(
            level: snapshot.level,
            boostHighValueTiles: enabled,
            softenInDarkMode: snapshot.softenInDarkMode
        ))
    }

    @discardableResult
    public func setSoftenInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.softenInDarkMode != enabled else {
            return false
        }
        return persist(TileShadowDepthSnapshot(
            level: snapshot.level,
            boostHighValueTiles: snapshot.boostHighValueTiles,
            softenInDarkMode: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TileShadowDepthSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileShadowDepthSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileShadowDepthError {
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
public enum TileShadowDepthVisualState: Equatable, Sendable {
    case flat
    case elevated
    case dramatic
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileShadowDepthCardView: View {
    public let snapshot: TileShadowDepthSnapshot
    public let onSelectLevel: ((TileShadowLevel) -> Void)?
    public let onToggleBoostHighValueTiles: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: TileShadowDepthSnapshot,
        onSelectLevel: ((TileShadowLevel) -> Void)? = nil,
        onToggleBoostHighValueTiles: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLevel = onSelectLevel
        self.onToggleBoostHighValueTiles = onToggleBoostHighValueTiles
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: TileShadowDepthVisualState {
        if !snapshot.hasShadow {
            return .flat
        }
        return snapshot.level == .deep ? .dramatic : .elevated
    }

    public var accessibilitySummary: String {
        var parts = ["Tile shadow depth: \(snapshot.statusLabel)"]
        guard snapshot.hasShadow else {
            return parts[0]
        }
        if snapshot.boostHighValueTiles {
            parts.append("High-value tile shadow boost enabled")
        }
        if snapshot.softenInDarkMode {
            parts.append("Dark mode shadow softening enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Shadow Depth")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileShadowLevel.allCases, id: \.self) { level in
                    Button(action: { onSelectLevel?(level) }) {
                        Text(level.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBoostHighValueTiles?() }) {
                    Text(snapshot.boostHighValueTiles ? "Boost: On" : "Boost: Off")
                        .font(.caption)
                }
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off")
                        .font(.caption)
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileShadowDepthErrorBannerView: View {
    public let error: TileShadowDepthError
    public let onReset: (() -> Void)?

    public init(error: TileShadowDepthError, onReset: (() -> Void)? = nil) {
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
