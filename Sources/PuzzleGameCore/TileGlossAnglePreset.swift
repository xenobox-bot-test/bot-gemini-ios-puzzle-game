import Foundation

public enum TileGlossAngleOption: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case topDown
    case diagonalLeft
    case diagonalRight

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .topDown:
            return "Top Down"
        case .diagonalLeft:
            return "Diagonal Left"
        case .diagonalRight:
            return "Diagonal Right"
        }
    }

    public var angleDegrees: Double {
        switch self {
        case .none:
            return 0.0
        case .topDown:
            return 90.0
        case .diagonalLeft:
            return 135.0
        case .diagonalRight:
            return 45.0
        }
    }
}

public struct TileGlossAnglePresetSnapshot: Codable, Equatable, Sendable {
    public let angle: TileGlossAngleOption
    public let softInDarkMode: Bool
    public let highTilesOnly: Bool

    public init(
        angle: TileGlossAngleOption = .diagonalRight,
        softInDarkMode: Bool = true,
        highTilesOnly: Bool = false
    ) {
        self.angle = angle
        self.softInDarkMode = softInDarkMode
        self.highTilesOnly = highTilesOnly
    }

    public var isEnabled: Bool {
        angle != .none
    }

    public func effectiveOpacity(isDarkMode: Bool = false, isHighValueTile: Bool = true) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if highTilesOnly && !isHighValueTile {
            return 0.0
        }
        if softInDarkMode && isDarkMode {
            return 0.12
        }
        return 0.24
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "None"
        }
        var suffixes: [String] = []
        if softInDarkMode {
            suffixes.append("dark-soft")
        }
        if highTilesOnly {
            suffixes.append("high-tiles-only")
        }
        if suffixes.isEmpty {
            return angle.displayName
        }
        return "\(angle.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileGlossAnglePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile gloss angle preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile gloss angle preset changes. Please try again."
        }
    }
}

public protocol TileGlossAnglePresetStore {
    func load() throws -> TileGlossAnglePresetSnapshot
    func save(_ snapshot: TileGlossAnglePresetSnapshot) throws
    func clear()
}

public final class InMemoryTileGlossAnglePresetStore: TileGlossAnglePresetStore {
    private var snapshot: TileGlossAnglePresetSnapshot

    public init(initialSnapshot: TileGlossAnglePresetSnapshot = TileGlossAnglePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileGlossAnglePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileGlossAnglePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileGlossAnglePresetSnapshot()
    }
}

public final class UserDefaultsTileGlossAnglePresetStore: TileGlossAnglePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_gloss_angle_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileGlossAnglePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileGlossAnglePresetSnapshot()
        }
        do {
            return try decoder.decode(TileGlossAnglePresetSnapshot.self, from: data)
        } catch {
            throw TileGlossAnglePresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileGlossAnglePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileGlossAnglePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileGlossAnglePresetController {
    private let store: TileGlossAnglePresetStore
    public private(set) var snapshot: TileGlossAnglePresetSnapshot
    public private(set) var lastError: TileGlossAnglePresetError?

    public init(store: TileGlossAnglePresetStore = InMemoryTileGlossAnglePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileGlossAnglePresetError {
            self.snapshot = TileGlossAnglePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileGlossAnglePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectAngle(_ angle: TileGlossAngleOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.angle != angle else {
            return false
        }
        let next = TileGlossAnglePresetSnapshot(
            angle: angle,
            softInDarkMode: snapshot.softInDarkMode,
            highTilesOnly: snapshot.highTilesOnly
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softInDarkMode != enabled else {
            return false
        }
        let next = TileGlossAnglePresetSnapshot(
            angle: snapshot.angle,
            softInDarkMode: enabled,
            highTilesOnly: snapshot.highTilesOnly
        )
        return persist(next)
    }

    @discardableResult
    public func setHighTilesOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.highTilesOnly != enabled else {
            return false
        }
        let next = TileGlossAnglePresetSnapshot(
            angle: snapshot.angle,
            softInDarkMode: snapshot.softInDarkMode,
            highTilesOnly: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileGlossAnglePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileGlossAnglePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileGlossAnglePresetError {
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

public enum TileGlossAnglePresetVisualState: Equatable, Sendable {
    case off
    case vertical
    case diagonal
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileGlossAnglePresetCardView: View {
    public let snapshot: TileGlossAnglePresetSnapshot
    public let onSelectAngle: ((TileGlossAngleOption) -> Void)?
    public let onToggleSoftInDarkMode: (() -> Void)?
    public let onToggleHighTilesOnly: (() -> Void)?

    public init(
        snapshot: TileGlossAnglePresetSnapshot,
        onSelectAngle: ((TileGlossAngleOption) -> Void)? = nil,
        onToggleSoftInDarkMode: (() -> Void)? = nil,
        onToggleHighTilesOnly: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectAngle = onSelectAngle
        self.onToggleSoftInDarkMode = onToggleSoftInDarkMode
        self.onToggleHighTilesOnly = onToggleHighTilesOnly
    }

    public var visualState: TileGlossAnglePresetVisualState {
        switch snapshot.angle {
        case .none:
            return .off
        case .topDown:
            return .vertical
        case .diagonalLeft, .diagonalRight:
            return .diagonal
        }
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var highTilesButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High Tiles Only: Disabled"
        }
        return snapshot.highTilesOnly ? "High Tiles Only: On" : "High Tiles Only: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile gloss angle: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.softInDarkMode {
            parts.append("Softened in dark mode")
        }
        if snapshot.highTilesOnly {
            parts.append("Applied to high-value tiles only")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Gloss Angle")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileGlossAngleOption.allCases, id: \.self) { angle in
                    Button(action: { onSelectAngle?(angle) }) {
                        Text(angle.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleSoftInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleHighTilesOnly?() }) {
                    Text(highTilesButtonLabel)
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
public struct TileGlossAnglePresetErrorBannerView: View {
    public let error: TileGlossAnglePresetError
    public let onReset: (() -> Void)?

    public init(error: TileGlossAnglePresetError, onReset: (() -> Void)? = nil) {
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
