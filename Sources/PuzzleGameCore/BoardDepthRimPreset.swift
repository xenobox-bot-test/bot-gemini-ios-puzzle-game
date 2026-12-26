import Foundation

public enum BoardDepthRimStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case low
    case medium
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .low:
            return "Low"
        case .medium:
            return "Medium"
        case .deep:
            return "Deep"
        }
    }

    public var rimDepth: Double {
        switch self {
        case .off:
            return 0.0
        case .low:
            return 0.1
        case .medium:
            return 0.2
        case .deep:
            return 0.32
        }
    }
}

public struct BoardDepthRimPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardDepthRimStyle
    public let followScoreTier: Bool
    public let dimInLowPowerMode: Bool

    public init(
        style: BoardDepthRimStyle = .low,
        followScoreTier: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.style = style
        self.followScoreTier = followScoreTier
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveRimDepth(isExpanded: Bool = false, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.rimDepth
        if followScoreTier && isExpanded {
            value *= 1.1
        }
        if dimInLowPowerMode && isLowPowerMode {
            value *= 0.5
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
        if dimInLowPowerMode {
            suffixes.append("eco")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardDepthRimPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board depth rim preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board depth rim preset changes. Please try again."
        }
    }
}

public protocol BoardDepthRimPresetStore {
    func load() throws -> BoardDepthRimPresetSnapshot
    func save(_ snapshot: BoardDepthRimPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardDepthRimPresetStore: BoardDepthRimPresetStore {
    private var snapshot: BoardDepthRimPresetSnapshot

    public init(initialSnapshot: BoardDepthRimPresetSnapshot = BoardDepthRimPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardDepthRimPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardDepthRimPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardDepthRimPresetSnapshot()
    }
}

public final class UserDefaultsBoardDepthRimPresetStore: BoardDepthRimPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_depth_rim_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardDepthRimPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardDepthRimPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardDepthRimPresetSnapshot.self, from: data)
        } catch {
            throw BoardDepthRimPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardDepthRimPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardDepthRimPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardDepthRimPresetController {
    private let store: BoardDepthRimPresetStore
    public private(set) var snapshot: BoardDepthRimPresetSnapshot
    public private(set) var lastError: BoardDepthRimPresetError?

    public init(store: BoardDepthRimPresetStore = InMemoryBoardDepthRimPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardDepthRimPresetError {
            self.snapshot = BoardDepthRimPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardDepthRimPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardDepthRimStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardDepthRimPresetSnapshot(
            style: style,
            followScoreTier: snapshot.followScoreTier,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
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
        let next = BoardDepthRimPresetSnapshot(
            style: snapshot.style,
            followScoreTier: enabled,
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
        let next = BoardDepthRimPresetSnapshot(
            style: snapshot.style,
            followScoreTier: snapshot.followScoreTier,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardDepthRimPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardDepthRimPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardDepthRimPresetError {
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

public enum BoardDepthRimPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardDepthRimPresetCardView: View {
    public let snapshot: BoardDepthRimPresetSnapshot
    public let onSelectStyle: ((BoardDepthRimStyle) -> Void)?
    public let onToggleFollowScoreTier: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardDepthRimPresetSnapshot,
        onSelectStyle: ((BoardDepthRimStyle) -> Void)? = nil,
        onToggleFollowScoreTier: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleFollowScoreTier = onToggleFollowScoreTier
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardDepthRimPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .low:
            return .light
        case .medium, .deep:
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
            return "Low Power Dim: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Low Power Dim: On" : "Low Power Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board depth rim: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.followScoreTier {
            parts.append("Follows score tier")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Dimmed in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Depth Rim")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardDepthRimStyle.allCases, id: \.self) { style in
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
                Button(action: { onToggleDimInLowPowerMode?() }) {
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
public struct BoardDepthRimPresetErrorBannerView: View {
    public let error: BoardDepthRimPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardDepthRimPresetError, onReset: (() -> Void)? = nil) {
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
