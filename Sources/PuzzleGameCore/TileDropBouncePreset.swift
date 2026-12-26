import Foundation

public enum TileDropBounceStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case springy
    case snappy

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .springy:
            return "Springy"
        case .snappy:
            return "Snappy"
        }
    }

    public var bounceAmplitude: Double {
        switch self {
        case .off:
            return 0.0
        case .subtle:
            return 0.08
        case .springy:
            return 0.16
        case .snappy:
            return 0.22
        }
    }
}

public struct TileDropBouncePresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileDropBounceStyle
    public let scaleWithTileValue: Bool
    public let reduceInLowPowerMode: Bool

    public init(
        style: TileDropBounceStyle = .subtle,
        scaleWithTileValue: Bool = true,
        reduceInLowPowerMode: Bool = true
    ) {
        self.style = style
        self.scaleWithTileValue = scaleWithTileValue
        self.reduceInLowPowerMode = reduceInLowPowerMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveBounceAmplitude(tileValue: Int = 2, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.bounceAmplitude
        if scaleWithTileValue && tileValue >= 512 {
            value *= 1.25
        }
        if reduceInLowPowerMode && isLowPowerMode {
            value *= 0.5
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if scaleWithTileValue {
            suffixes.append("scaled")
        }
        if reduceInLowPowerMode {
            suffixes.append("eco")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileDropBouncePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile drop bounce preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile drop bounce preset changes. Please try again."
        }
    }
}

public protocol TileDropBouncePresetStore {
    func load() throws -> TileDropBouncePresetSnapshot
    func save(_ snapshot: TileDropBouncePresetSnapshot) throws
    func clear()
}

public final class InMemoryTileDropBouncePresetStore: TileDropBouncePresetStore {
    private var snapshot: TileDropBouncePresetSnapshot

    public init(initialSnapshot: TileDropBouncePresetSnapshot = TileDropBouncePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileDropBouncePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileDropBouncePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileDropBouncePresetSnapshot()
    }
}

public final class UserDefaultsTileDropBouncePresetStore: TileDropBouncePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_drop_bounce_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileDropBouncePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileDropBouncePresetSnapshot()
        }
        do {
            return try decoder.decode(TileDropBouncePresetSnapshot.self, from: data)
        } catch {
            throw TileDropBouncePresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileDropBouncePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileDropBouncePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileDropBouncePresetController {
    private let store: TileDropBouncePresetStore
    public private(set) var snapshot: TileDropBouncePresetSnapshot
    public private(set) var lastError: TileDropBouncePresetError?

    public init(store: TileDropBouncePresetStore = InMemoryTileDropBouncePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileDropBouncePresetError {
            self.snapshot = TileDropBouncePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileDropBouncePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileDropBounceStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileDropBouncePresetSnapshot(
            style: style,
            scaleWithTileValue: snapshot.scaleWithTileValue,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setScaleWithTileValue(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.scaleWithTileValue != enabled else {
            return false
        }
        let next = TileDropBouncePresetSnapshot(
            style: snapshot.style,
            scaleWithTileValue: enabled,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.reduceInLowPowerMode != enabled else {
            return false
        }
        let next = TileDropBouncePresetSnapshot(
            style: snapshot.style,
            scaleWithTileValue: snapshot.scaleWithTileValue,
            reduceInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileDropBouncePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileDropBouncePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileDropBouncePresetError {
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

public enum TileDropBouncePresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileDropBouncePresetCardView: View {
    public let snapshot: TileDropBouncePresetSnapshot
    public let onSelectStyle: ((TileDropBounceStyle) -> Void)?
    public let onToggleScaleWithTileValue: (() -> Void)?
    public let onToggleReduceInLowPowerMode: (() -> Void)?

    public init(
        snapshot: TileDropBouncePresetSnapshot,
        onSelectStyle: ((TileDropBounceStyle) -> Void)? = nil,
        onToggleScaleWithTileValue: (() -> Void)? = nil,
        onToggleReduceInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleScaleWithTileValue = onToggleScaleWithTileValue
        self.onToggleReduceInLowPowerMode = onToggleReduceInLowPowerMode
    }

    public var visualState: TileDropBouncePresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .subtle:
            return .light
        case .springy, .snappy:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Value Scale: Disabled"
        }
        return snapshot.scaleWithTileValue ? "Value Scale: On" : "Value Scale: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Low Power Cut: Disabled"
        }
        return snapshot.reduceInLowPowerMode ? "Low Power Cut: On" : "Low Power Cut: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile drop bounce: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.scaleWithTileValue {
            parts.append("Scaled for high-value tiles")
        }
        if snapshot.reduceInLowPowerMode {
            parts.append("Reduced in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Drop Bounce")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileDropBounceStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleScaleWithTileValue?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleReduceInLowPowerMode?() }) {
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
public struct TileDropBouncePresetErrorBannerView: View {
    public let error: TileDropBouncePresetError
    public let onReset: (() -> Void)?

    public init(error: TileDropBouncePresetError, onReset: (() -> Void)? = nil) {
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
