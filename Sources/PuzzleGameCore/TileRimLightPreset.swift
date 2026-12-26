import Foundation

public enum TileRimLightIntensity: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case medium
    case bright

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .medium:
            return "Medium"
        case .bright:
            return "Bright"
        }
    }

    public var opacityValue: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 0.16
        case .medium:
            return 0.30
        case .bright:
            return 0.45
        }
    }
}

public struct TileRimLightPresetSnapshot: Codable, Equatable, Sendable {
    public let intensity: TileRimLightIntensity
    public let topEdgeFocus: Bool
    public let dimInLowPowerMode: Bool

    public init(
        intensity: TileRimLightIntensity = .soft,
        topEdgeFocus: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.intensity = intensity
        self.topEdgeFocus = topEdgeFocus
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isEnabled: Bool {
        intensity != .off
    }

    public func effectiveOpacity(isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if dimInLowPowerMode && isLowPowerMode {
            return intensity.opacityValue * 0.5
        }
        return intensity.opacityValue
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if topEdgeFocus {
            suffixes.append("top-edge")
        }
        if dimInLowPowerMode {
            suffixes.append("power-safe")
        }
        if suffixes.isEmpty {
            return intensity.displayName
        }
        return "\(intensity.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileRimLightPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile rim light preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile rim light preset changes. Please try again."
        }
    }
}

public protocol TileRimLightPresetStore {
    func load() throws -> TileRimLightPresetSnapshot
    func save(_ snapshot: TileRimLightPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileRimLightPresetStore: TileRimLightPresetStore {
    private var snapshot: TileRimLightPresetSnapshot

    public init(initialSnapshot: TileRimLightPresetSnapshot = TileRimLightPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileRimLightPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileRimLightPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileRimLightPresetSnapshot()
    }
}

public final class UserDefaultsTileRimLightPresetStore: TileRimLightPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_rim_light_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileRimLightPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileRimLightPresetSnapshot()
        }
        do {
            return try decoder.decode(TileRimLightPresetSnapshot.self, from: data)
        } catch {
            throw TileRimLightPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileRimLightPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileRimLightPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileRimLightPresetController {
    private let store: TileRimLightPresetStore
    public private(set) var snapshot: TileRimLightPresetSnapshot
    public private(set) var lastError: TileRimLightPresetError?

    public init(store: TileRimLightPresetStore = InMemoryTileRimLightPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileRimLightPresetError {
            self.snapshot = TileRimLightPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileRimLightPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectIntensity(_ intensity: TileRimLightIntensity) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.intensity != intensity else {
            return false
        }
        let next = TileRimLightPresetSnapshot(
            intensity: intensity,
            topEdgeFocus: snapshot.topEdgeFocus,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setTopEdgeFocus(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.topEdgeFocus != enabled else {
            return false
        }
        let next = TileRimLightPresetSnapshot(
            intensity: snapshot.intensity,
            topEdgeFocus: enabled,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setDimInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.dimInLowPowerMode != enabled else {
            return false
        }
        let next = TileRimLightPresetSnapshot(
            intensity: snapshot.intensity,
            topEdgeFocus: snapshot.topEdgeFocus,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileRimLightPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileRimLightPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileRimLightPresetError {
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

public enum TileRimLightPresetVisualState: Equatable, Sendable {
    case off
    case gentle
    case crisp
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileRimLightPresetCardView: View {
    public let snapshot: TileRimLightPresetSnapshot
    public let onSelectIntensity: ((TileRimLightIntensity) -> Void)?
    public let onToggleTopEdgeFocus: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: TileRimLightPresetSnapshot,
        onSelectIntensity: ((TileRimLightIntensity) -> Void)? = nil,
        onToggleTopEdgeFocus: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectIntensity = onSelectIntensity
        self.onToggleTopEdgeFocus = onToggleTopEdgeFocus
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: TileRimLightPresetVisualState {
        switch snapshot.intensity {
        case .off:
            return .off
        case .soft:
            return .gentle
        case .medium, .bright:
            return .crisp
        }
    }

    public var topEdgeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Top Edge: Disabled"
        }
        return snapshot.topEdgeFocus ? "Top Edge: On" : "Top Edge: Off"
    }

    public var powerSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Safe: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Power Safe: On" : "Power Safe: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile rim light: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.topEdgeFocus {
            parts.append("Focused along the top edge")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Dimmed in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Rim Light")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileRimLightIntensity.allCases, id: \.self) { intensity in
                    Button(action: { onSelectIntensity?(intensity) }) {
                        Text(intensity.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleTopEdgeFocus?() }) {
                    Text(topEdgeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleDimInLowPowerMode?() }) {
                    Text(powerSafeButtonLabel)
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
public struct TileRimLightPresetErrorBannerView: View {
    public let error: TileRimLightPresetError
    public let onReset: (() -> Void)?

    public init(error: TileRimLightPresetError, onReset: (() -> Void)? = nil) {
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
