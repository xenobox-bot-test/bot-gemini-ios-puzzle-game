import Foundation

public enum ComboGlowMode: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case vivid
    case electric

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .vivid:
            return "Vivid"
        case .electric:
            return "Electric"
        }
    }

    public var glowRadiusPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 6.0
        case .vivid:
            return 12.0
        case .electric:
            return 20.0
        }
    }
}

public struct ComboGlowStyleSnapshot: Codable, Equatable, Sendable {
    public static let allowedMinimumComboCounts: [Int] = [2, 3, 4, 5]
    public static let defaultMinimumComboCount: Int = 3

    public let mode: ComboGlowMode
    public let minimumComboCount: Int
    public let pulseWithSound: Bool

    public init(
        mode: ComboGlowMode = .vivid,
        minimumComboCount: Int = defaultMinimumComboCount,
        pulseWithSound: Bool = true
    ) {
        self.mode = mode
        if Self.allowedMinimumComboCounts.contains(minimumComboCount) {
            self.minimumComboCount = minimumComboCount
        } else {
            self.minimumComboCount = Self.defaultMinimumComboCount
        }
        self.pulseWithSound = pulseWithSound
    }

    public func shouldGlow(forComboCount comboCount: Int) -> Bool {
        guard mode != .off else {
            return false
        }
        return comboCount >= minimumComboCount
    }

    public var statusLabel: String {
        guard mode != .off else {
            return "Off"
        }
        let suffix = pulseWithSound ? ", pulse" : ""
        return "\(mode.displayName) (\(minimumComboCount)x+\(suffix))"
    }
}

public enum ComboGlowStyleError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Combo glow style settings could not be loaded."
        case .saveFailed:
            return "Combo glow style settings could not be saved."
        }
    }
}

public protocol ComboGlowStyleStore {
    func load() throws -> ComboGlowStyleSnapshot
    func save(_ snapshot: ComboGlowStyleSnapshot) throws
    func clear()
}

public final class InMemoryComboGlowStyleStore: ComboGlowStyleStore {
    private var snapshot: ComboGlowStyleSnapshot

    public init(initialSnapshot: ComboGlowStyleSnapshot = ComboGlowStyleSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> ComboGlowStyleSnapshot {
        snapshot
    }

    public func save(_ snapshot: ComboGlowStyleSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = ComboGlowStyleSnapshot()
    }
}

public final class UserDefaultsComboGlowStyleStore: ComboGlowStyleStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.combo_glow_style.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> ComboGlowStyleSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return ComboGlowStyleSnapshot()
        }
        let decoded: ComboGlowStyleSnapshot
        do {
            decoded = try decoder.decode(ComboGlowStyleSnapshot.self, from: data)
        } catch {
            throw ComboGlowStyleError.corruptedData
        }
        guard let rawObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawCombo = rawObject["minimumComboCount"] as? Int,
              ComboGlowStyleSnapshot.allowedMinimumComboCounts.contains(rawCombo) else {
            throw ComboGlowStyleError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: ComboGlowStyleSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw ComboGlowStyleError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class ComboGlowStyleController {
    private let store: ComboGlowStyleStore
    public private(set) var snapshot: ComboGlowStyleSnapshot
    public private(set) var lastError: ComboGlowStyleError?

    public init(store: ComboGlowStyleStore = InMemoryComboGlowStyleStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as ComboGlowStyleError {
            self.snapshot = ComboGlowStyleSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = ComboGlowStyleSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectMode(_ mode: ComboGlowMode) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.mode != mode else {
            return false
        }
        return persist(ComboGlowStyleSnapshot(
            mode: mode,
            minimumComboCount: snapshot.minimumComboCount,
            pulseWithSound: snapshot.pulseWithSound
        ))
    }

    @discardableResult
    public func selectMinimumComboCount(_ count: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard ComboGlowStyleSnapshot.allowedMinimumComboCounts.contains(count) else {
            return false
        }
        guard snapshot.minimumComboCount != count else {
            return false
        }
        return persist(ComboGlowStyleSnapshot(
            mode: snapshot.mode,
            minimumComboCount: count,
            pulseWithSound: snapshot.pulseWithSound
        ))
    }

    @discardableResult
    public func setPulseWithSound(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.pulseWithSound != enabled else {
            return false
        }
        return persist(ComboGlowStyleSnapshot(
            mode: snapshot.mode,
            minimumComboCount: snapshot.minimumComboCount,
            pulseWithSound: enabled
        ))
    }

    public func shouldGlow(forComboCount comboCount: Int) -> Bool {
        snapshot.shouldGlow(forComboCount: comboCount)
    }

    public func reset() {
        store.clear()
        snapshot = ComboGlowStyleSnapshot()
        lastError = nil
    }

    private func persist(_ updated: ComboGlowStyleSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as ComboGlowStyleError {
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
public enum ComboGlowStyleVisualState: Equatable, Sendable {
    case off
    case glowing
    case energized
}

@available(macOS 11.0, iOS 14.0, *)
public struct ComboGlowStyleCardView: View {
    public let snapshot: ComboGlowStyleSnapshot
    public let onSelectMode: ((ComboGlowMode) -> Void)?
    public let onSelectMinimumComboCount: ((Int) -> Void)?
    public let onTogglePulseWithSound: (() -> Void)?

    public init(
        snapshot: ComboGlowStyleSnapshot,
        onSelectMode: ((ComboGlowMode) -> Void)? = nil,
        onSelectMinimumComboCount: ((Int) -> Void)? = nil,
        onTogglePulseWithSound: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectMode = onSelectMode
        self.onSelectMinimumComboCount = onSelectMinimumComboCount
        self.onTogglePulseWithSound = onTogglePulseWithSound
    }

    public var visualState: ComboGlowStyleVisualState {
        if snapshot.mode == .off {
            return .off
        }
        return snapshot.mode == .electric ? .energized : .glowing
    }

    public var accessibilitySummary: String {
        var parts = ["Combo glow style: \(snapshot.statusLabel)"]
        guard snapshot.mode != .off else {
            return parts[0]
        }
        if snapshot.pulseWithSound {
            parts.append("Pulse synced with sound")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Combo Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(ComboGlowMode.allCases, id: \.self) { mode in
                    Button(action: { onSelectMode?(mode) }) {
                        Text(mode.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 6) {
                ForEach(ComboGlowStyleSnapshot.allowedMinimumComboCounts, id: \.self) { count in
                    Button(action: { onSelectMinimumComboCount?(count) }) {
                        Text("\(count)x+")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                    }
                }
            }

            Button(action: { onTogglePulseWithSound?() }) {
                Text(snapshot.pulseWithSound ? "Sound Pulse: On" : "Sound Pulse: Off")
                    .font(.caption)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct ComboGlowStyleErrorBannerView: View {
    public let error: ComboGlowStyleError
    public let onReset: (() -> Void)?

    public init(error: ComboGlowStyleError, onReset: (() -> Void)? = nil) {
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
