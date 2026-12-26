import Foundation

public enum BoardAmbientGlowStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case warm
    case vivid

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .warm:
            return "Warm"
        case .vivid:
            return "Vivid"
        }
    }

    public var glowIntensity: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 0.12
        case .warm:
            return 0.22
        case .vivid:
            return 0.34
        }
    }
}

public struct BoardAmbientGlowPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardAmbientGlowStyle
    public let followScoreTier: Bool
    public let softenInDarkMode: Bool

    public init(
        style: BoardAmbientGlowStyle = .soft,
        followScoreTier: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.followScoreTier = followScoreTier
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveGlowIntensity(isExpanded: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.glowIntensity
        if followScoreTier && isExpanded {
            value *= 1.15
        }
        if softenInDarkMode && isDarkMode {
            value *= 0.65
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if followScoreTier {
            suffixes.append("tiered")
        }
        if softenInDarkMode {
            suffixes.append("dark-soft")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardAmbientGlowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board ambient glow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board ambient glow preset changes. Please try again."
        }
    }
}

public protocol BoardAmbientGlowPresetStore {
    func load() throws -> BoardAmbientGlowPresetSnapshot
    func save(_ snapshot: BoardAmbientGlowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardAmbientGlowPresetStore: BoardAmbientGlowPresetStore {
    private var snapshot: BoardAmbientGlowPresetSnapshot

    public init(initialSnapshot: BoardAmbientGlowPresetSnapshot = BoardAmbientGlowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardAmbientGlowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardAmbientGlowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardAmbientGlowPresetSnapshot()
    }
}

public final class UserDefaultsBoardAmbientGlowPresetStore: BoardAmbientGlowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_ambient_glow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardAmbientGlowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardAmbientGlowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardAmbientGlowPresetSnapshot.self, from: data)
        } catch {
            throw BoardAmbientGlowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardAmbientGlowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardAmbientGlowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardAmbientGlowPresetController {
    private let store: BoardAmbientGlowPresetStore
    public private(set) var snapshot: BoardAmbientGlowPresetSnapshot
    public private(set) var lastError: BoardAmbientGlowPresetError?

    public init(store: BoardAmbientGlowPresetStore = InMemoryBoardAmbientGlowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardAmbientGlowPresetError {
            self.snapshot = BoardAmbientGlowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardAmbientGlowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardAmbientGlowStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardAmbientGlowPresetSnapshot(
            style: style,
            followScoreTier: snapshot.followScoreTier,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setFollowScoreTier(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.followScoreTier != enabled else {
            return false
        }
        let next = BoardAmbientGlowPresetSnapshot(
            style: snapshot.style,
            followScoreTier: enabled,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenInDarkMode != enabled else {
            return false
        }
        let next = BoardAmbientGlowPresetSnapshot(
            style: snapshot.style,
            followScoreTier: snapshot.followScoreTier,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardAmbientGlowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardAmbientGlowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardAmbientGlowPresetError {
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

public enum BoardAmbientGlowPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardAmbientGlowPresetCardView: View {
    public let snapshot: BoardAmbientGlowPresetSnapshot
    public let onSelectStyle: ((BoardAmbientGlowStyle) -> Void)?
    public let onToggleFollowScoreTier: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardAmbientGlowPresetSnapshot,
        onSelectStyle: ((BoardAmbientGlowStyle) -> Void)? = nil,
        onToggleFollowScoreTier: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleFollowScoreTier = onToggleFollowScoreTier
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: BoardAmbientGlowPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .soft:
            return .light
        case .warm, .vivid:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Score Tier: Disabled"
        }
        return snapshot.followScoreTier ? "Score Tier: On" : "Score Tier: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board ambient glow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.followScoreTier {
            parts.append("Follows score tier")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Ambient Glow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardAmbientGlowStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleFollowScoreTier?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSoftenInDarkMode?() }) {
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
public struct BoardAmbientGlowPresetErrorBannerView: View {
    public let error: BoardAmbientGlowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardAmbientGlowPresetError, onReset: (() -> Void)? = nil) {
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
