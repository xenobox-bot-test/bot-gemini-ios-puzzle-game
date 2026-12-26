import Foundation

public enum TileFaceGrainStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case fine
    case textured
    case coarse

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .fine:
            return "Fine"
        case .textured:
            return "Textured"
        case .coarse:
            return "Coarse"
        }
    }

    public var grainOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .fine:
            return 0.06
        case .textured:
            return 0.14
        case .coarse:
            return 0.24
        }
    }
}

public struct TileFaceGrainPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileFaceGrainStyle
    public let deepenOnWarmTheme: Bool
    public let reduceInLowPowerMode: Bool

    public init(
        style: TileFaceGrainStyle = .fine,
        deepenOnWarmTheme: Bool = true,
        reduceInLowPowerMode: Bool = true
    ) {
        self.style = style
        self.deepenOnWarmTheme = deepenOnWarmTheme
        self.reduceInLowPowerMode = reduceInLowPowerMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveGrainOpacity(isWarmTheme: Bool = false, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.grainOpacity
        if deepenOnWarmTheme && isWarmTheme {
            value *= 1.2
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
        if deepenOnWarmTheme {
            suffixes.append("warm-deepen")
        }
        if reduceInLowPowerMode {
            suffixes.append("power-reduce")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileFaceGrainPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile face grain preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile face grain preset changes. Please try again."
        }
    }
}

public protocol TileFaceGrainPresetStore {
    func load() throws -> TileFaceGrainPresetSnapshot
    func save(_ snapshot: TileFaceGrainPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileFaceGrainPresetStore: TileFaceGrainPresetStore {
    private var snapshot: TileFaceGrainPresetSnapshot

    public init(initialSnapshot: TileFaceGrainPresetSnapshot = TileFaceGrainPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileFaceGrainPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileFaceGrainPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileFaceGrainPresetSnapshot()
    }
}

public final class UserDefaultsTileFaceGrainPresetStore: TileFaceGrainPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_face_grain_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileFaceGrainPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileFaceGrainPresetSnapshot()
        }
        do {
            return try decoder.decode(TileFaceGrainPresetSnapshot.self, from: data)
        } catch {
            throw TileFaceGrainPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileFaceGrainPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileFaceGrainPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileFaceGrainPresetController {
    private let store: TileFaceGrainPresetStore
    public private(set) var snapshot: TileFaceGrainPresetSnapshot
    public private(set) var lastError: TileFaceGrainPresetError?

    public init(store: TileFaceGrainPresetStore = InMemoryTileFaceGrainPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileFaceGrainPresetError {
            self.snapshot = TileFaceGrainPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileFaceGrainPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileFaceGrainStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileFaceGrainPresetSnapshot(
            style: style,
            deepenOnWarmTheme: snapshot.deepenOnWarmTheme,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setDeepenOnWarmTheme(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.deepenOnWarmTheme != enabled else {
            return false
        }
        let next = TileFaceGrainPresetSnapshot(
            style: snapshot.style,
            deepenOnWarmTheme: enabled,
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
        let next = TileFaceGrainPresetSnapshot(
            style: snapshot.style,
            deepenOnWarmTheme: snapshot.deepenOnWarmTheme,
            reduceInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileFaceGrainPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileFaceGrainPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileFaceGrainPresetError {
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

public enum TileFaceGrainPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileFaceGrainPresetCardView: View {
    public let snapshot: TileFaceGrainPresetSnapshot
    public let onSelectStyle: ((TileFaceGrainStyle) -> Void)?
    public let onToggleDeepenOnWarmTheme: (() -> Void)?
    public let onToggleReduceInLowPowerMode: (() -> Void)?

    public init(
        snapshot: TileFaceGrainPresetSnapshot,
        onSelectStyle: ((TileFaceGrainStyle) -> Void)? = nil,
        onToggleDeepenOnWarmTheme: (() -> Void)? = nil,
        onToggleReduceInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleDeepenOnWarmTheme = onToggleDeepenOnWarmTheme
        self.onToggleReduceInLowPowerMode = onToggleReduceInLowPowerMode
    }

    public var visualState: TileFaceGrainPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .fine:
            return .light
        case .textured, .coarse:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Warm Deepen: Disabled"
        }
        return snapshot.deepenOnWarmTheme ? "Warm Deepen: On" : "Warm Deepen: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Reduce: Disabled"
        }
        return snapshot.reduceInLowPowerMode ? "Power Reduce: On" : "Power Reduce: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile face grain: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.deepenOnWarmTheme {
            parts.append("Deepened on warm themes")
        }
        if snapshot.reduceInLowPowerMode {
            parts.append("Reduced in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Face Grain")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileFaceGrainStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleDeepenOnWarmTheme?() }) {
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
public struct TileFaceGrainPresetErrorBannerView: View {
    public let error: TileFaceGrainPresetError
    public let onReset: (() -> Void)?

    public init(error: TileFaceGrainPresetError, onReset: (() -> Void)? = nil) {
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
