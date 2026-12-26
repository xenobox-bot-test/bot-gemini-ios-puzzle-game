import Foundation

public enum BoardInlayLineStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case hairline
    case inset
    case framed

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .hairline:
            return "Hairline"
        case .inset:
            return "Inset"
        case .framed:
            return "Framed"
        }
    }

    public var inlayWeight: Double {
        switch self {
        case .off:
            return 0.0
        case .hairline:
            return 0.08
        case .inset:
            return 0.18
        case .framed:
            return 0.3
        }
    }
}

public struct BoardInlayLinePresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardInlayLineStyle
    public let followScoreTier: Bool
    public let dimInLowPowerMode: Bool

    public init(
        style: BoardInlayLineStyle = .hairline,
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

    public func effectiveInlayWeight(isExpanded: Bool = false, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.inlayWeight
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

public enum BoardInlayLinePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board inlay line preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board inlay line preset changes. Please try again."
        }
    }
}

public protocol BoardInlayLinePresetStore {
    func load() throws -> BoardInlayLinePresetSnapshot
    func save(_ snapshot: BoardInlayLinePresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardInlayLinePresetStore: BoardInlayLinePresetStore {
    private var snapshot: BoardInlayLinePresetSnapshot

    public init(initialSnapshot: BoardInlayLinePresetSnapshot = BoardInlayLinePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardInlayLinePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardInlayLinePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardInlayLinePresetSnapshot()
    }
}

public final class UserDefaultsBoardInlayLinePresetStore: BoardInlayLinePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_inlay_line_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardInlayLinePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardInlayLinePresetSnapshot()
        }
        do {
            return try decoder.decode(BoardInlayLinePresetSnapshot.self, from: data)
        } catch {
            throw BoardInlayLinePresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardInlayLinePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardInlayLinePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardInlayLinePresetController {
    private let store: BoardInlayLinePresetStore
    public private(set) var snapshot: BoardInlayLinePresetSnapshot
    public private(set) var lastError: BoardInlayLinePresetError?

    public init(store: BoardInlayLinePresetStore = InMemoryBoardInlayLinePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardInlayLinePresetError {
            self.snapshot = BoardInlayLinePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardInlayLinePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardInlayLineStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardInlayLinePresetSnapshot(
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
        let next = BoardInlayLinePresetSnapshot(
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
        let next = BoardInlayLinePresetSnapshot(
            style: snapshot.style,
            followScoreTier: snapshot.followScoreTier,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardInlayLinePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardInlayLinePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardInlayLinePresetError {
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

public enum BoardInlayLinePresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardInlayLinePresetCardView: View {
    public let snapshot: BoardInlayLinePresetSnapshot
    public let onSelectStyle: ((BoardInlayLineStyle) -> Void)?
    public let onToggleFollowScoreTier: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardInlayLinePresetSnapshot,
        onSelectStyle: ((BoardInlayLineStyle) -> Void)? = nil,
        onToggleFollowScoreTier: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleFollowScoreTier = onToggleFollowScoreTier
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardInlayLinePresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .hairline:
            return .light
        case .inset, .framed:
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
        var parts = ["Board inlay line: \(snapshot.statusLabel)"]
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
                Text("Board Inlay Line")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardInlayLineStyle.allCases, id: \.self) { style in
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
public struct BoardInlayLinePresetErrorBannerView: View {
    public let error: BoardInlayLinePresetError
    public let onReset: (() -> Void)?

    public init(error: BoardInlayLinePresetError, onReset: (() -> Void)? = nil) {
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
