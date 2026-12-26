import Foundation

public enum BoardTintOverlayStrength: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case whisper
    case mild
    case vivid

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .whisper:
            return "Whisper"
        case .mild:
            return "Mild"
        case .vivid:
            return "Vivid"
        }
    }

    public var opacityLevel: Double {
        switch self {
        case .none:
            return 0.0
        case .whisper:
            return 0.06
        case .mild:
            return 0.14
        case .vivid:
            return 0.24
        }
    }
}

public struct BoardTintOverlayPresetSnapshot: Codable, Equatable, Sendable {
    public let strength: BoardTintOverlayStrength
    public let followSystemAppearance: Bool
    public let pauseWhenGameOver: Bool

    public init(
        strength: BoardTintOverlayStrength = .whisper,
        followSystemAppearance: Bool = true,
        pauseWhenGameOver: Bool = true
    ) {
        self.strength = strength
        self.followSystemAppearance = followSystemAppearance
        self.pauseWhenGameOver = pauseWhenGameOver
    }

    public var isVisible: Bool {
        strength != .none
    }

    public func effectiveOpacity(isDarkMode: Bool = false, isGameOver: Bool = false) -> Double {
        guard isVisible else {
            return 0.0
        }
        if pauseWhenGameOver && isGameOver {
            return 0.0
        }
        if followSystemAppearance && isDarkMode {
            return strength.opacityLevel * 0.75
        }
        return strength.opacityLevel
    }

    public var statusLabel: String {
        guard isVisible else {
            return "None"
        }
        var suffixes: [String] = []
        if followSystemAppearance {
            suffixes.append("auto-appearance")
        }
        if pauseWhenGameOver {
            suffixes.append("game-over-clear")
        }
        if suffixes.isEmpty {
            return strength.displayName
        }
        return "\(strength.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardTintOverlayPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board tint overlay preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board tint overlay preset changes. Please try again."
        }
    }
}

public protocol BoardTintOverlayPresetStore {
    func load() throws -> BoardTintOverlayPresetSnapshot
    func save(_ snapshot: BoardTintOverlayPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardTintOverlayPresetStore: BoardTintOverlayPresetStore {
    private var snapshot: BoardTintOverlayPresetSnapshot

    public init(initialSnapshot: BoardTintOverlayPresetSnapshot = BoardTintOverlayPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardTintOverlayPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardTintOverlayPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardTintOverlayPresetSnapshot()
    }
}

public final class UserDefaultsBoardTintOverlayPresetStore: BoardTintOverlayPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_tint_overlay_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardTintOverlayPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardTintOverlayPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardTintOverlayPresetSnapshot.self, from: data)
        } catch {
            throw BoardTintOverlayPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardTintOverlayPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardTintOverlayPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardTintOverlayPresetController {
    private let store: BoardTintOverlayPresetStore
    public private(set) var snapshot: BoardTintOverlayPresetSnapshot
    public private(set) var lastError: BoardTintOverlayPresetError?

    public init(store: BoardTintOverlayPresetStore = InMemoryBoardTintOverlayPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardTintOverlayPresetError {
            self.snapshot = BoardTintOverlayPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardTintOverlayPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStrength(_ strength: BoardTintOverlayStrength) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.strength != strength else {
            return false
        }
        let next = BoardTintOverlayPresetSnapshot(
            strength: strength,
            followSystemAppearance: snapshot.followSystemAppearance,
            pauseWhenGameOver: snapshot.pauseWhenGameOver
        )
        return persist(next)
    }

    @discardableResult
    public func setFollowSystemAppearance(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.followSystemAppearance != enabled else {
            return false
        }
        let next = BoardTintOverlayPresetSnapshot(
            strength: snapshot.strength,
            followSystemAppearance: enabled,
            pauseWhenGameOver: snapshot.pauseWhenGameOver
        )
        return persist(next)
    }

    @discardableResult
    public func setPauseWhenGameOver(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.pauseWhenGameOver != enabled else {
            return false
        }
        let next = BoardTintOverlayPresetSnapshot(
            strength: snapshot.strength,
            followSystemAppearance: snapshot.followSystemAppearance,
            pauseWhenGameOver: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardTintOverlayPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardTintOverlayPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardTintOverlayPresetError {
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

public enum BoardTintOverlayPresetVisualState: Equatable, Sendable {
    case clear
    case soft
    case vibrant
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardTintOverlayPresetCardView: View {
    public let snapshot: BoardTintOverlayPresetSnapshot
    public let onSelectStrength: ((BoardTintOverlayStrength) -> Void)?
    public let onToggleFollowSystemAppearance: (() -> Void)?
    public let onTogglePauseWhenGameOver: (() -> Void)?

    public init(
        snapshot: BoardTintOverlayPresetSnapshot,
        onSelectStrength: ((BoardTintOverlayStrength) -> Void)? = nil,
        onToggleFollowSystemAppearance: (() -> Void)? = nil,
        onTogglePauseWhenGameOver: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStrength = onSelectStrength
        self.onToggleFollowSystemAppearance = onToggleFollowSystemAppearance
        self.onTogglePauseWhenGameOver = onTogglePauseWhenGameOver
    }

    public var visualState: BoardTintOverlayPresetVisualState {
        switch snapshot.strength {
        case .none:
            return .clear
        case .whisper, .mild:
            return .soft
        case .vivid:
            return .vibrant
        }
    }

    public var appearanceButtonLabel: String {
        guard snapshot.isVisible else {
            return "Auto Appearance: Disabled"
        }
        return snapshot.followSystemAppearance ? "Auto Appearance: On" : "Auto Appearance: Off"
    }

    public var gameOverButtonLabel: String {
        guard snapshot.isVisible else {
            return "Clear on Game Over: Disabled"
        }
        return snapshot.pauseWhenGameOver ? "Clear on Game Over: On" : "Clear on Game Over: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board tint overlay: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.followSystemAppearance {
            parts.append("Adapts to system appearance")
        }
        if snapshot.pauseWhenGameOver {
            parts.append("Clears when game ends")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Tint Overlay")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardTintOverlayStrength.allCases, id: \.self) { strength in
                    Button(action: { onSelectStrength?(strength) }) {
                        Text(strength.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleFollowSystemAppearance?() }) {
                    Text(appearanceButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onTogglePauseWhenGameOver?() }) {
                    Text(gameOverButtonLabel)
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
public struct BoardTintOverlayPresetErrorBannerView: View {
    public let error: BoardTintOverlayPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardTintOverlayPresetError, onReset: (() -> Void)? = nil) {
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
