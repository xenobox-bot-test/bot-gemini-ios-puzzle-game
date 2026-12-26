import Foundation

public enum BoardGlowFrameOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case aurora
    case neon

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .aurora:
            return "Aurora"
        case .neon:
            return "Neon"
        }
    }

    public var baseRadiusPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 6.0
        case .aurora:
            return 12.0
        case .neon:
            return 18.0
        }
    }
}

public struct BoardGlowFramePresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardGlowFrameOption
    public let pulseOnCombo: Bool
    public let dimInLowPowerMode: Bool

    public init(
        style: BoardGlowFrameOption = .soft,
        pulseOnCombo: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.style = style
        self.pulseOnCombo = pulseOnCombo
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isVisible: Bool {
        style != .off
    }

    public func effectiveGlowRadiusPoints(
        forComboCount comboCount: Int,
        isLowPowerMode: Bool = false
    ) -> Double {
        guard isVisible else {
            return 0.0
        }
        let clampedCombo = max(comboCount, 0)
        var radius = style.baseRadiusPoints
        if pulseOnCombo && clampedCombo > 0 {
            let bonusFactor = min(Double(clampedCombo) * 0.15, 0.75)
            radius *= (1.0 + bonusFactor)
        }
        if dimInLowPowerMode && isLowPowerMode {
            radius *= 0.5
        }
        return radius
    }

    public var statusLabel: String {
        guard isVisible else {
            return "Off"
        }
        var flags: [String] = []
        if pulseOnCombo {
            flags.append("combo")
        }
        if dimInLowPowerMode {
            flags.append("eco")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum BoardGlowFramePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board glow frame settings could not be loaded."
        case .saveFailed:
            return "Board glow frame settings could not be saved."
        }
    }
}

public protocol BoardGlowFramePresetStore {
    func load() throws -> BoardGlowFramePresetSnapshot
    func save(_ snapshot: BoardGlowFramePresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardGlowFramePresetStore: BoardGlowFramePresetStore {
    private var snapshot: BoardGlowFramePresetSnapshot

    public init(initialSnapshot: BoardGlowFramePresetSnapshot = BoardGlowFramePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardGlowFramePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardGlowFramePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardGlowFramePresetSnapshot()
    }
}

public final class UserDefaultsBoardGlowFramePresetStore: BoardGlowFramePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_glow_frame_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardGlowFramePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardGlowFramePresetSnapshot()
        }
        do {
            return try decoder.decode(BoardGlowFramePresetSnapshot.self, from: data)
        } catch {
            throw BoardGlowFramePresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardGlowFramePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardGlowFramePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardGlowFramePresetController {
    private let store: BoardGlowFramePresetStore
    public private(set) var snapshot: BoardGlowFramePresetSnapshot
    public private(set) var lastError: BoardGlowFramePresetError?

    public init(store: BoardGlowFramePresetStore = InMemoryBoardGlowFramePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardGlowFramePresetError {
            self.snapshot = BoardGlowFramePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardGlowFramePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardGlowFrameOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(BoardGlowFramePresetSnapshot(
            style: style,
            pulseOnCombo: snapshot.pulseOnCombo,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        ))
    }

    @discardableResult
    public func setPulseOnCombo(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.pulseOnCombo != enabled else {
            return false
        }
        return persist(BoardGlowFramePresetSnapshot(
            style: snapshot.style,
            pulseOnCombo: enabled,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        ))
    }

    @discardableResult
    public func setDimInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.dimInLowPowerMode != enabled else {
            return false
        }
        return persist(BoardGlowFramePresetSnapshot(
            style: snapshot.style,
            pulseOnCombo: snapshot.pulseOnCombo,
            dimInLowPowerMode: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardGlowFramePresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardGlowFramePresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardGlowFramePresetError {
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
public enum BoardGlowFramePresetVisualState: Equatable, Sendable {
    case hidden
    case calm
    case radiant
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardGlowFramePresetCardView: View {
    public let snapshot: BoardGlowFramePresetSnapshot
    public let onSelectStyle: ((BoardGlowFrameOption) -> Void)?
    public let onTogglePulseOnCombo: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardGlowFramePresetSnapshot,
        onSelectStyle: ((BoardGlowFrameOption) -> Void)? = nil,
        onTogglePulseOnCombo: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onTogglePulseOnCombo = onTogglePulseOnCombo
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardGlowFramePresetVisualState {
        switch snapshot.style {
        case .off:
            return .hidden
        case .soft:
            return .calm
        case .aurora, .neon:
            return .radiant
        }
    }

    public var comboPulseButtonLabel: String {
        guard snapshot.isVisible else {
            return "Combo Pulse: Disabled"
        }
        return snapshot.pulseOnCombo ? "Combo Pulse: On" : "Combo Pulse: Off"
    }

    public var ecoDimButtonLabel: String {
        guard snapshot.isVisible else {
            return "Eco Dim: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Eco Dim: On" : "Eco Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board glow frame: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.pulseOnCombo {
            parts.append("Combo pulse enabled")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Low power dimming enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Glow Frame")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardGlowFrameOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onTogglePulseOnCombo?() }) {
                    Text(comboPulseButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleDimInLowPowerMode?() }) {
                    Text(ecoDimButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardGlowFramePresetErrorBannerView: View {
    public let error: BoardGlowFramePresetError
    public let onReset: (() -> Void)?

    public init(error: BoardGlowFramePresetError, onReset: (() -> Void)? = nil) {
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
