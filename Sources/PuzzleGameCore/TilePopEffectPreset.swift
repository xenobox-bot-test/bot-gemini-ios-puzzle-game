import Foundation

public enum TilePopEffectOption: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case subtle
    case bounce
    case elastic

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .subtle:
            return "Subtle"
        case .bounce:
            return "Bounce"
        case .elastic:
            return "Elastic"
        }
    }

    public var basePeakScale: Double {
        switch self {
        case .none:
            return 1.0
        case .subtle:
            return 1.06
        case .bounce:
            return 1.14
        case .elastic:
            return 1.22
        }
    }
}

public struct TilePopEffectPresetSnapshot: Codable, Equatable, Sendable {
    public let effect: TilePopEffectOption
    public let scaleWithCombo: Bool
    public let respectReduceMotion: Bool

    public init(
        effect: TilePopEffectOption = .subtle,
        scaleWithCombo: Bool = true,
        respectReduceMotion: Bool = true
    ) {
        self.effect = effect
        self.scaleWithCombo = scaleWithCombo
        self.respectReduceMotion = respectReduceMotion
    }

    public var isAnimated: Bool {
        effect != .none
    }

    public func effectivePeakScale(
        forComboCount comboCount: Int,
        intensity: Double = 1.0,
        isReduceMotionEnabled: Bool = false
    ) -> Double {
        guard isAnimated else {
            return 1.0
        }
        guard intensity.isFinite, intensity >= 0.0 else {
            return 1.0
        }
        if respectReduceMotion && isReduceMotionEnabled {
            return 1.0
        }
        let clampedIntensity = min(intensity, 2.0)
        let baseDelta = (effect.basePeakScale - 1.0) * clampedIntensity
        let clampedCombo = max(comboCount, 0)
        let comboMultiplier: Double
        if scaleWithCombo && clampedCombo > 0 {
            comboMultiplier = min(1.0 + Double(clampedCombo) * 0.1, 1.6)
        } else {
            comboMultiplier = 1.0
        }
        return 1.0 + baseDelta * comboMultiplier
    }

    public var statusLabel: String {
        guard isAnimated else {
            return "None"
        }
        var flags: [String] = []
        if scaleWithCombo {
            flags.append("combo")
        }
        if respectReduceMotion {
            flags.append("motion-safe")
        }
        guard !flags.isEmpty else {
            return effect.displayName
        }
        return "\(effect.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum TilePopEffectPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile pop effect settings could not be loaded."
        case .saveFailed:
            return "Tile pop effect settings could not be saved."
        }
    }
}

public protocol TilePopEffectPresetStore {
    func load() throws -> TilePopEffectPresetSnapshot
    func save(_ snapshot: TilePopEffectPresetSnapshot) throws
    func clear()
}

public final class InMemoryTilePopEffectPresetStore: TilePopEffectPresetStore {
    private var snapshot: TilePopEffectPresetSnapshot

    public init(initialSnapshot: TilePopEffectPresetSnapshot = TilePopEffectPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TilePopEffectPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TilePopEffectPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TilePopEffectPresetSnapshot()
    }
}

public final class UserDefaultsTilePopEffectPresetStore: TilePopEffectPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_pop_effect_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TilePopEffectPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TilePopEffectPresetSnapshot()
        }
        do {
            return try decoder.decode(TilePopEffectPresetSnapshot.self, from: data)
        } catch {
            throw TilePopEffectPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TilePopEffectPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TilePopEffectPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TilePopEffectPresetController {
    private let store: TilePopEffectPresetStore
    public private(set) var snapshot: TilePopEffectPresetSnapshot
    public private(set) var lastError: TilePopEffectPresetError?

    public init(store: TilePopEffectPresetStore = InMemoryTilePopEffectPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TilePopEffectPresetError {
            self.snapshot = TilePopEffectPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TilePopEffectPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectEffect(_ effect: TilePopEffectOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.effect != effect else {
            return false
        }
        return persist(TilePopEffectPresetSnapshot(
            effect: effect,
            scaleWithCombo: snapshot.scaleWithCombo,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setScaleWithCombo(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isAnimated else {
            return false
        }
        guard snapshot.scaleWithCombo != enabled else {
            return false
        }
        return persist(TilePopEffectPresetSnapshot(
            effect: snapshot.effect,
            scaleWithCombo: enabled,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setRespectReduceMotion(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isAnimated else {
            return false
        }
        guard snapshot.respectReduceMotion != enabled else {
            return false
        }
        return persist(TilePopEffectPresetSnapshot(
            effect: snapshot.effect,
            scaleWithCombo: snapshot.scaleWithCombo,
            respectReduceMotion: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TilePopEffectPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TilePopEffectPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TilePopEffectPresetError {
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
public enum TilePopEffectPresetVisualState: Equatable, Sendable {
    case still
    case gentle
    case lively
}

@available(macOS 11.0, iOS 14.0, *)
public struct TilePopEffectPresetCardView: View {
    public let snapshot: TilePopEffectPresetSnapshot
    public let onSelectEffect: ((TilePopEffectOption) -> Void)?
    public let onToggleScaleWithCombo: (() -> Void)?
    public let onToggleRespectReduceMotion: (() -> Void)?

    public init(
        snapshot: TilePopEffectPresetSnapshot,
        onSelectEffect: ((TilePopEffectOption) -> Void)? = nil,
        onToggleScaleWithCombo: (() -> Void)? = nil,
        onToggleRespectReduceMotion: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectEffect = onSelectEffect
        self.onToggleScaleWithCombo = onToggleScaleWithCombo
        self.onToggleRespectReduceMotion = onToggleRespectReduceMotion
    }

    public var visualState: TilePopEffectPresetVisualState {
        switch snapshot.effect {
        case .none:
            return .still
        case .subtle:
            return .gentle
        case .bounce, .elastic:
            return .lively
        }
    }

    public var comboScaleButtonLabel: String {
        guard snapshot.isAnimated else {
            return "Combo Scale: Disabled"
        }
        return snapshot.scaleWithCombo ? "Combo Scale: On" : "Combo Scale: Off"
    }

    public var motionSafeButtonLabel: String {
        guard snapshot.isAnimated else {
            return "Motion Safe: Disabled"
        }
        return snapshot.respectReduceMotion ? "Motion Safe: On" : "Motion Safe: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile pop effect: \(snapshot.statusLabel)"]
        guard snapshot.isAnimated else {
            return parts[0]
        }
        if snapshot.scaleWithCombo {
            parts.append("Combo scaling enabled")
        }
        if snapshot.respectReduceMotion {
            parts.append("Reduce motion respected")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Pop Effect")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TilePopEffectOption.allCases, id: \.self) { effect in
                    Button(action: { onSelectEffect?(effect) }) {
                        Text(effect.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleScaleWithCombo?() }) {
                    Text(comboScaleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isAnimated)
                Button(action: { onToggleRespectReduceMotion?() }) {
                    Text(motionSafeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isAnimated)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TilePopEffectPresetErrorBannerView: View {
    public let error: TilePopEffectPresetError
    public let onReset: (() -> Void)?

    public init(error: TilePopEffectPresetError, onReset: (() -> Void)? = nil) {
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
