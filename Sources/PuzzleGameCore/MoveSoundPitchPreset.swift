import Foundation

public enum MoveSoundPitchScale: String, Codable, Equatable, Sendable, CaseIterable {
    case flat
    case ascending
    case pentatonic
    case arcade

    public var displayName: String {
        switch self {
        case .flat:
            return "Flat"
        case .ascending:
            return "Ascending"
        case .pentatonic:
            return "Pentatonic"
        case .arcade:
            return "Arcade"
        }
    }

    public var maxStepSemitones: Double {
        switch self {
        case .flat:
            return 0.0
        case .ascending:
            return 1.0
        case .pentatonic:
            return 2.0
        case .arcade:
            return 3.0
        }
    }
}

public struct MoveSoundPitchPresetSnapshot: Codable, Equatable, Sendable {
    public let scale: MoveSoundPitchScale
    public let scaleWithCombo: Bool
    public let respectSilentMode: Bool

    public init(
        scale: MoveSoundPitchScale = .pentatonic,
        scaleWithCombo: Bool = true,
        respectSilentMode: Bool = true
    ) {
        self.scale = scale
        self.scaleWithCombo = scaleWithCombo
        self.respectSilentMode = respectSilentMode
    }

    public var isPitchVaried: Bool {
        scale != .flat
    }

    public func pitchMultiplier(forComboCount comboCount: Int, isMuted: Bool = false) -> Double {
        if isMuted && respectSilentMode {
            return 0.0
        }
        guard isPitchVaried, scaleWithCombo, comboCount > 0 else {
            return 1.0
        }
        let clampedCombo = min(comboCount, 8)
        let semitones = Double(clampedCombo - 1) * (scale.maxStepSemitones / 2.0)
        let multiplier = pow(2.0, semitones / 12.0)
        guard multiplier.isFinite, multiplier > 0.0 else {
            return 1.0
        }
        return multiplier
    }

    public var statusLabel: String {
        var flags: [String] = []
        if isPitchVaried && scaleWithCombo {
            flags.append("combo")
        }
        if respectSilentMode {
            flags.append("silent-safe")
        }
        guard !flags.isEmpty else {
            return scale.displayName
        }
        return "\(scale.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum MoveSoundPitchPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Move sound pitch settings could not be loaded."
        case .saveFailed:
            return "Move sound pitch settings could not be saved."
        }
    }
}

public protocol MoveSoundPitchPresetStore {
    func load() throws -> MoveSoundPitchPresetSnapshot
    func save(_ snapshot: MoveSoundPitchPresetSnapshot) throws
    func clear()
}

public final class InMemoryMoveSoundPitchPresetStore: MoveSoundPitchPresetStore {
    private var snapshot: MoveSoundPitchPresetSnapshot

    public init(initialSnapshot: MoveSoundPitchPresetSnapshot = MoveSoundPitchPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MoveSoundPitchPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: MoveSoundPitchPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MoveSoundPitchPresetSnapshot()
    }
}

public final class UserDefaultsMoveSoundPitchPresetStore: MoveSoundPitchPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.move_sound_pitch_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MoveSoundPitchPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MoveSoundPitchPresetSnapshot()
        }
        do {
            return try decoder.decode(MoveSoundPitchPresetSnapshot.self, from: data)
        } catch {
            throw MoveSoundPitchPresetError.corruptedData
        }
    }

    public func save(_ snapshot: MoveSoundPitchPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MoveSoundPitchPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MoveSoundPitchPresetController {
    private let store: MoveSoundPitchPresetStore
    public private(set) var snapshot: MoveSoundPitchPresetSnapshot
    public private(set) var lastError: MoveSoundPitchPresetError?

    public init(store: MoveSoundPitchPresetStore = InMemoryMoveSoundPitchPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MoveSoundPitchPresetError {
            self.snapshot = MoveSoundPitchPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MoveSoundPitchPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectScale(_ scale: MoveSoundPitchScale) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.scale != scale else {
            return false
        }
        return persist(MoveSoundPitchPresetSnapshot(
            scale: scale,
            scaleWithCombo: snapshot.scaleWithCombo,
            respectSilentMode: snapshot.respectSilentMode
        ))
    }

    @discardableResult
    public func setScaleWithCombo(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isPitchVaried else {
            return false
        }
        guard snapshot.scaleWithCombo != enabled else {
            return false
        }
        return persist(MoveSoundPitchPresetSnapshot(
            scale: snapshot.scale,
            scaleWithCombo: enabled,
            respectSilentMode: snapshot.respectSilentMode
        ))
    }

    @discardableResult
    public func setRespectSilentMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.respectSilentMode != enabled else {
            return false
        }
        return persist(MoveSoundPitchPresetSnapshot(
            scale: snapshot.scale,
            scaleWithCombo: snapshot.scaleWithCombo,
            respectSilentMode: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = MoveSoundPitchPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: MoveSoundPitchPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MoveSoundPitchPresetError {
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
public enum MoveSoundPitchPresetVisualState: Equatable, Sendable {
    case flat
    case melodic
    case energetic
}

@available(macOS 11.0, iOS 14.0, *)
public struct MoveSoundPitchPresetCardView: View {
    public let snapshot: MoveSoundPitchPresetSnapshot
    public let onSelectScale: ((MoveSoundPitchScale) -> Void)?
    public let onToggleScaleWithCombo: (() -> Void)?
    public let onToggleRespectSilentMode: (() -> Void)?

    public init(
        snapshot: MoveSoundPitchPresetSnapshot,
        onSelectScale: ((MoveSoundPitchScale) -> Void)? = nil,
        onToggleScaleWithCombo: (() -> Void)? = nil,
        onToggleRespectSilentMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectScale = onSelectScale
        self.onToggleScaleWithCombo = onToggleScaleWithCombo
        self.onToggleRespectSilentMode = onToggleRespectSilentMode
    }

    public var visualState: MoveSoundPitchPresetVisualState {
        switch snapshot.scale {
        case .flat:
            return .flat
        case .ascending, .pentatonic:
            return .melodic
        case .arcade:
            return .energetic
        }
    }

    public var comboButtonLabel: String {
        guard snapshot.isPitchVaried else {
            return "Combo: Disabled"
        }
        return snapshot.scaleWithCombo ? "Combo: On" : "Combo: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Move sound pitch: \(snapshot.statusLabel)"]
        if snapshot.isPitchVaried && snapshot.scaleWithCombo {
            parts.append("Combo pitch scaling enabled")
        }
        if snapshot.respectSilentMode {
            parts.append("Silent mode respected")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Sound Pitch")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(MoveSoundPitchScale.allCases, id: \.self) { scale in
                    Button(action: { onSelectScale?(scale) }) {
                        Text(scale.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleScaleWithCombo?() }) {
                    Text(comboButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isPitchVaried)
                Button(action: { onToggleRespectSilentMode?() }) {
                    Text(snapshot.respectSilentMode ? "Silent Safe: On" : "Silent Safe: Off")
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
public struct MoveSoundPitchPresetErrorBannerView: View {
    public let error: MoveSoundPitchPresetError
    public let onReset: (() -> Void)?

    public init(error: MoveSoundPitchPresetError, onReset: (() -> Void)? = nil) {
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
