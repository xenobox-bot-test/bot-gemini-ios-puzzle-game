import Foundation

public enum TileCornerShadeStrength: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case soft
    case medium
    case deep

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .soft:
            return "Soft"
        case .medium:
            return "Medium"
        case .deep:
            return "Deep"
        }
    }

    public var opacityLevel: Double {
        switch self {
        case .none:
            return 0.0
        case .soft:
            return 0.08
        case .medium:
            return 0.16
        case .deep:
            return 0.26
        }
    }
}

public struct TileCornerShadePresetSnapshot: Codable, Equatable, Sendable {
    public let strength: TileCornerShadeStrength
    public let bottomCornersOnly: Bool
    public let reduceInDarkMode: Bool

    public init(
        strength: TileCornerShadeStrength = .soft,
        bottomCornersOnly: Bool = true,
        reduceInDarkMode: Bool = true
    ) {
        self.strength = strength
        self.bottomCornersOnly = bottomCornersOnly
        self.reduceInDarkMode = reduceInDarkMode
    }

    public var isEnabled: Bool {
        strength != .none
    }

    public func effectiveOpacity(isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if reduceInDarkMode && isDarkMode {
            return strength.opacityLevel * 0.5
        }
        return strength.opacityLevel
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "None"
        }
        var suffixes: [String] = []
        if bottomCornersOnly {
            suffixes.append("bottom-only")
        }
        if reduceInDarkMode {
            suffixes.append("dark-soft")
        }
        if suffixes.isEmpty {
            return strength.displayName
        }
        return "\(strength.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileCornerShadePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile corner shade preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile corner shade preset changes. Please try again."
        }
    }
}

public protocol TileCornerShadePresetStore {
    func load() throws -> TileCornerShadePresetSnapshot
    func save(_ snapshot: TileCornerShadePresetSnapshot) throws
    func clear()
}

public final class InMemoryTileCornerShadePresetStore: TileCornerShadePresetStore {
    private var snapshot: TileCornerShadePresetSnapshot

    public init(initialSnapshot: TileCornerShadePresetSnapshot = TileCornerShadePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileCornerShadePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileCornerShadePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileCornerShadePresetSnapshot()
    }
}

public final class UserDefaultsTileCornerShadePresetStore: TileCornerShadePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_corner_shade_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileCornerShadePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileCornerShadePresetSnapshot()
        }
        do {
            return try decoder.decode(TileCornerShadePresetSnapshot.self, from: data)
        } catch {
            throw TileCornerShadePresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileCornerShadePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileCornerShadePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileCornerShadePresetController {
    private let store: TileCornerShadePresetStore
    public private(set) var snapshot: TileCornerShadePresetSnapshot
    public private(set) var lastError: TileCornerShadePresetError?

    public init(store: TileCornerShadePresetStore = InMemoryTileCornerShadePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileCornerShadePresetError {
            self.snapshot = TileCornerShadePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileCornerShadePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStrength(_ strength: TileCornerShadeStrength) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.strength != strength else {
            return false
        }
        let next = TileCornerShadePresetSnapshot(
            strength: strength,
            bottomCornersOnly: snapshot.bottomCornersOnly,
            reduceInDarkMode: snapshot.reduceInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setBottomCornersOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.bottomCornersOnly != enabled else {
            return false
        }
        let next = TileCornerShadePresetSnapshot(
            strength: snapshot.strength,
            bottomCornersOnly: enabled,
            reduceInDarkMode: snapshot.reduceInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setReduceInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.reduceInDarkMode != enabled else {
            return false
        }
        let next = TileCornerShadePresetSnapshot(
            strength: snapshot.strength,
            bottomCornersOnly: snapshot.bottomCornersOnly,
            reduceInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileCornerShadePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileCornerShadePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileCornerShadePresetError {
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

public enum TileCornerShadePresetVisualState: Equatable, Sendable {
    case off
    case light
    case shaded
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileCornerShadePresetCardView: View {
    public let snapshot: TileCornerShadePresetSnapshot
    public let onSelectStrength: ((TileCornerShadeStrength) -> Void)?
    public let onToggleBottomCornersOnly: (() -> Void)?
    public let onToggleReduceInDarkMode: (() -> Void)?

    public init(
        snapshot: TileCornerShadePresetSnapshot,
        onSelectStrength: ((TileCornerShadeStrength) -> Void)? = nil,
        onToggleBottomCornersOnly: (() -> Void)? = nil,
        onToggleReduceInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStrength = onSelectStrength
        self.onToggleBottomCornersOnly = onToggleBottomCornersOnly
        self.onToggleReduceInDarkMode = onToggleReduceInDarkMode
    }

    public var visualState: TileCornerShadePresetVisualState {
        switch snapshot.strength {
        case .none:
            return .off
        case .soft:
            return .light
        case .medium, .deep:
            return .shaded
        }
    }

    public var bottomCornersButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Bottom Only: Disabled"
        }
        return snapshot.bottomCornersOnly ? "Bottom Only: On" : "Bottom Only: Off"
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.reduceInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile corner shade: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.bottomCornersOnly {
            parts.append("Applied to bottom corners only")
        }
        if snapshot.reduceInDarkMode {
            parts.append("Reduced in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Corner Shade")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileCornerShadeStrength.allCases, id: \.self) { strength in
                    Button(action: { onSelectStrength?(strength) }) {
                        Text(strength.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBottomCornersOnly?() }) {
                    Text(bottomCornersButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleReduceInDarkMode?() }) {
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
public struct TileCornerShadePresetErrorBannerView: View {
    public let error: TileCornerShadePresetError
    public let onReset: (() -> Void)?

    public init(error: TileCornerShadePresetError, onReset: (() -> Void)? = nil) {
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
