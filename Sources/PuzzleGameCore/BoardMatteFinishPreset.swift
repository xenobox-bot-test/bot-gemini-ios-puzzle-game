import Foundation

public enum BoardMatteFinishLevel: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case smooth
    case velvety
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .smooth:
            return "Smooth"
        case .velvety:
            return "Velvety"
        case .deep:
            return "Deep"
        }
    }

    public var grainOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .smooth:
            return 0.05
        case .velvety:
            return 0.10
        case .deep:
            return 0.16
        }
    }
}

public struct BoardMatteFinishPresetSnapshot: Codable, Equatable, Sendable {
    public let level: BoardMatteFinishLevel
    public let warmInDarkMode: Bool
    public let reduceInLowPowerMode: Bool

    public init(
        level: BoardMatteFinishLevel = .smooth,
        warmInDarkMode: Bool = true,
        reduceInLowPowerMode: Bool = true
    ) {
        self.level = level
        self.warmInDarkMode = warmInDarkMode
        self.reduceInLowPowerMode = reduceInLowPowerMode
    }

    public var isEnabled: Bool {
        level != .off
    }

    public func effectiveGrainOpacity(isDarkMode: Bool = false, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if reduceInLowPowerMode && isLowPowerMode {
            return level.grainOpacity * 0.5
        }
        if warmInDarkMode && isDarkMode {
            return level.grainOpacity * 0.8
        }
        return level.grainOpacity
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if warmInDarkMode {
            suffixes.append("dark-warm")
        }
        if reduceInLowPowerMode {
            suffixes.append("power-safe")
        }
        if suffixes.isEmpty {
            return level.displayName
        }
        return "\(level.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardMatteFinishPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board matte finish preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board matte finish preset changes. Please try again."
        }
    }
}

public protocol BoardMatteFinishPresetStore {
    func load() throws -> BoardMatteFinishPresetSnapshot
    func save(_ snapshot: BoardMatteFinishPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardMatteFinishPresetStore: BoardMatteFinishPresetStore {
    private var snapshot: BoardMatteFinishPresetSnapshot

    public init(initialSnapshot: BoardMatteFinishPresetSnapshot = BoardMatteFinishPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardMatteFinishPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardMatteFinishPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardMatteFinishPresetSnapshot()
    }
}

public final class UserDefaultsBoardMatteFinishPresetStore: BoardMatteFinishPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_matte_finish_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardMatteFinishPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardMatteFinishPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardMatteFinishPresetSnapshot.self, from: data)
        } catch {
            throw BoardMatteFinishPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardMatteFinishPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardMatteFinishPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardMatteFinishPresetController {
    private let store: BoardMatteFinishPresetStore
    public private(set) var snapshot: BoardMatteFinishPresetSnapshot
    public private(set) var lastError: BoardMatteFinishPresetError?

    public init(store: BoardMatteFinishPresetStore = InMemoryBoardMatteFinishPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardMatteFinishPresetError {
            self.snapshot = BoardMatteFinishPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardMatteFinishPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLevel(_ level: BoardMatteFinishLevel) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.level != level else {
            return false
        }
        let next = BoardMatteFinishPresetSnapshot(
            level: level,
            warmInDarkMode: snapshot.warmInDarkMode,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setWarmInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.warmInDarkMode != enabled else {
            return false
        }
        let next = BoardMatteFinishPresetSnapshot(
            level: snapshot.level,
            warmInDarkMode: enabled,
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
        let next = BoardMatteFinishPresetSnapshot(
            level: snapshot.level,
            warmInDarkMode: snapshot.warmInDarkMode,
            reduceInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardMatteFinishPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardMatteFinishPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardMatteFinishPresetError {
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

public enum BoardMatteFinishPresetVisualState: Equatable, Sendable {
    case off
    case soft
    case dense
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardMatteFinishPresetCardView: View {
    public let snapshot: BoardMatteFinishPresetSnapshot
    public let onSelectLevel: ((BoardMatteFinishLevel) -> Void)?
    public let onToggleWarmInDarkMode: (() -> Void)?
    public let onToggleReduceInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardMatteFinishPresetSnapshot,
        onSelectLevel: ((BoardMatteFinishLevel) -> Void)? = nil,
        onToggleWarmInDarkMode: (() -> Void)? = nil,
        onToggleReduceInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLevel = onSelectLevel
        self.onToggleWarmInDarkMode = onToggleWarmInDarkMode
        self.onToggleReduceInLowPowerMode = onToggleReduceInLowPowerMode
    }

    public var visualState: BoardMatteFinishPresetVisualState {
        switch snapshot.level {
        case .off:
            return .off
        case .smooth:
            return .soft
        case .velvety, .deep:
            return .dense
        }
    }

    public var darkWarmButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Warm: Disabled"
        }
        return snapshot.warmInDarkMode ? "Dark Warm: On" : "Dark Warm: Off"
    }

    public var powerSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Safe: Disabled"
        }
        return snapshot.reduceInLowPowerMode ? "Power Safe: On" : "Power Safe: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board matte finish: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.warmInDarkMode {
            parts.append("Warmed in dark mode")
        }
        if snapshot.reduceInLowPowerMode {
            parts.append("Reduced in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Matte Finish")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardMatteFinishLevel.allCases, id: \.self) { level in
                    Button(action: { onSelectLevel?(level) }) {
                        Text(level.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleWarmInDarkMode?() }) {
                    Text(darkWarmButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleReduceInLowPowerMode?() }) {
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
public struct BoardMatteFinishPresetErrorBannerView: View {
    public let error: BoardMatteFinishPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardMatteFinishPresetError, onReset: (() -> Void)? = nil) {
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
