import Foundation

public enum BoardOuterShadowStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case grounded
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .grounded:
            return "Grounded"
        case .deep:
            return "Deep"
        }
    }

    public var shadowRadius: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 8.0
        case .grounded:
            return 16.0
        case .deep:
            return 24.0
        }
    }
}

public struct BoardOuterShadowPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardOuterShadowStyle
    public let liftOnActiveMove: Bool
    public let softenInDarkMode: Bool

    public init(
        style: BoardOuterShadowStyle = .soft,
        liftOnActiveMove: Bool = true,
        softenInDarkMode: Bool = true
    ) {
        self.style = style
        self.liftOnActiveMove = liftOnActiveMove
        self.softenInDarkMode = softenInDarkMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveShadowRadius(isMoving: Bool = false, isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.shadowRadius
        if liftOnActiveMove && isMoving {
            value *= 1.15
        }
        if softenInDarkMode && isDarkMode {
            value *= 0.6
        }
        return min(max(value, 0.0), 32.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if liftOnActiveMove {
            suffixes.append("active-lift")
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

public enum BoardOuterShadowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board outer shadow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board outer shadow preset changes. Please try again."
        }
    }
}

public protocol BoardOuterShadowPresetStore {
    func load() throws -> BoardOuterShadowPresetSnapshot
    func save(_ snapshot: BoardOuterShadowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardOuterShadowPresetStore: BoardOuterShadowPresetStore {
    private var snapshot: BoardOuterShadowPresetSnapshot

    public init(initialSnapshot: BoardOuterShadowPresetSnapshot = BoardOuterShadowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardOuterShadowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardOuterShadowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardOuterShadowPresetSnapshot()
    }
}

public final class UserDefaultsBoardOuterShadowPresetStore: BoardOuterShadowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_outer_shadow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardOuterShadowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardOuterShadowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardOuterShadowPresetSnapshot.self, from: data)
        } catch {
            throw BoardOuterShadowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardOuterShadowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardOuterShadowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardOuterShadowPresetController {
    private let store: BoardOuterShadowPresetStore
    public private(set) var snapshot: BoardOuterShadowPresetSnapshot
    public private(set) var lastError: BoardOuterShadowPresetError?

    public init(store: BoardOuterShadowPresetStore = InMemoryBoardOuterShadowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardOuterShadowPresetError {
            self.snapshot = BoardOuterShadowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardOuterShadowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardOuterShadowStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardOuterShadowPresetSnapshot(
            style: style,
            liftOnActiveMove: snapshot.liftOnActiveMove,
            softenInDarkMode: snapshot.softenInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setLiftOnActiveMove(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.liftOnActiveMove != enabled else {
            return false
        }
        let next = BoardOuterShadowPresetSnapshot(
            style: snapshot.style,
            liftOnActiveMove: enabled,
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
        let next = BoardOuterShadowPresetSnapshot(
            style: snapshot.style,
            liftOnActiveMove: snapshot.liftOnActiveMove,
            softenInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardOuterShadowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardOuterShadowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardOuterShadowPresetError {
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

public enum BoardOuterShadowPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardOuterShadowPresetCardView: View {
    public let snapshot: BoardOuterShadowPresetSnapshot
    public let onSelectStyle: ((BoardOuterShadowStyle) -> Void)?
    public let onToggleLiftOnActiveMove: (() -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardOuterShadowPresetSnapshot,
        onSelectStyle: ((BoardOuterShadowStyle) -> Void)? = nil,
        onToggleLiftOnActiveMove: (() -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleLiftOnActiveMove = onToggleLiftOnActiveMove
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
    }

    public var visualState: BoardOuterShadowPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .soft:
            return .light
        case .grounded, .deep:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Active Lift: Disabled"
        }
        return snapshot.liftOnActiveMove ? "Active Lift: On" : "Active Lift: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board outer shadow: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.liftOnActiveMove {
            parts.append("Lifted during active moves")
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Outer Shadow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardOuterShadowStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleLiftOnActiveMove?() }) {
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
public struct BoardOuterShadowPresetErrorBannerView: View {
    public let error: BoardOuterShadowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardOuterShadowPresetError, onReset: (() -> Void)? = nil) {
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
