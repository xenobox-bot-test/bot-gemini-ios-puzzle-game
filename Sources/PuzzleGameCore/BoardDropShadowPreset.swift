import Foundation

public enum BoardDropShadowOption: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case soft
    case ambient
    case elevated

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .soft:
            return "Soft"
        case .ambient:
            return "Ambient"
        case .elevated:
            return "Elevated"
        }
    }

    public var radiusPoints: Double {
        switch self {
        case .none:
            return 0.0
        case .soft:
            return 6.0
        case .ambient:
            return 12.0
        case .elevated:
            return 20.0
        }
    }
}

public struct BoardDropShadowPresetSnapshot: Codable, Equatable, Sendable {
    public let depth: BoardDropShadowOption
    public let softenInDarkMode: Bool
    public let tintWithBoardTheme: Bool

    public init(
        depth: BoardDropShadowOption = .soft,
        softenInDarkMode: Bool = true,
        tintWithBoardTheme: Bool = false
    ) {
        self.depth = depth
        self.softenInDarkMode = softenInDarkMode
        self.tintWithBoardTheme = tintWithBoardTheme
    }

    public var hasShadow: Bool {
        depth != .none
    }

    public func effectiveRadiusPoints(isDarkMode: Bool = false) -> Double {
        guard hasShadow else {
            return 0.0
        }
        if softenInDarkMode && isDarkMode {
            return max(2.0, depth.radiusPoints * 0.5)
        }
        return depth.radiusPoints
    }

    public var statusLabel: String {
        guard hasShadow else {
            return "None"
        }
        var suffixes: [String] = []
        if softenInDarkMode {
            suffixes.append("dark-soft")
        }
        if tintWithBoardTheme {
            suffixes.append("tinted")
        }
        if suffixes.isEmpty {
            return depth.displayName
        }
        return "\(depth.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardDropShadowPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board drop shadow preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board drop shadow preset changes. Please try again."
        }
    }
}

public protocol BoardDropShadowPresetStore {
    func load() throws -> BoardDropShadowPresetSnapshot
    func save(_ snapshot: BoardDropShadowPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardDropShadowPresetStore: BoardDropShadowPresetStore {
    private var snapshot: BoardDropShadowPresetSnapshot

    public init(initialSnapshot: BoardDropShadowPresetSnapshot = BoardDropShadowPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardDropShadowPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardDropShadowPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardDropShadowPresetSnapshot()
    }
}

public final class UserDefaultsBoardDropShadowPresetStore: BoardDropShadowPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_drop_shadow_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardDropShadowPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardDropShadowPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardDropShadowPresetSnapshot.self, from: data)
        } catch {
            throw BoardDropShadowPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardDropShadowPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardDropShadowPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardDropShadowPresetController {
    private let store: BoardDropShadowPresetStore
    public private(set) var snapshot: BoardDropShadowPresetSnapshot
    public private(set) var lastError: BoardDropShadowPresetError?

    public init(store: BoardDropShadowPresetStore = InMemoryBoardDropShadowPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardDropShadowPresetError {
            self.snapshot = BoardDropShadowPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardDropShadowPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectDepth(_ depth: BoardDropShadowOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.depth != depth else {
            return false
        }
        let next = BoardDropShadowPresetSnapshot(
            depth: depth,
            softenInDarkMode: snapshot.softenInDarkMode,
            tintWithBoardTheme: snapshot.tintWithBoardTheme
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hasShadow else {
            return false
        }
        guard snapshot.softenInDarkMode != enabled else {
            return false
        }
        let next = BoardDropShadowPresetSnapshot(
            depth: snapshot.depth,
            softenInDarkMode: enabled,
            tintWithBoardTheme: snapshot.tintWithBoardTheme
        )
        return persist(next)
    }

    @discardableResult
    public func setTintWithBoardTheme(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hasShadow else {
            return false
        }
        guard snapshot.tintWithBoardTheme != enabled else {
            return false
        }
        let next = BoardDropShadowPresetSnapshot(
            depth: snapshot.depth,
            softenInDarkMode: snapshot.softenInDarkMode,
            tintWithBoardTheme: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardDropShadowPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardDropShadowPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardDropShadowPresetError {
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

public enum BoardDropShadowPresetVisualState: Equatable, Sendable {
    case flat
    case gentle
    case lifted
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardDropShadowPresetCardView: View {
    public let snapshot: BoardDropShadowPresetSnapshot
    public let onSelectDepth: ((BoardDropShadowOption) -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?
    public let onToggleTintWithBoardTheme: (() -> Void)?

    public init(
        snapshot: BoardDropShadowPresetSnapshot,
        onSelectDepth: ((BoardDropShadowOption) -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil,
        onToggleTintWithBoardTheme: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectDepth = onSelectDepth
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
        self.onToggleTintWithBoardTheme = onToggleTintWithBoardTheme
    }

    public var visualState: BoardDropShadowPresetVisualState {
        switch snapshot.depth {
        case .none:
            return .flat
        case .soft:
            return .gentle
        case .ambient, .elevated:
            return .lifted
        }
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.hasShadow else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var themeTintButtonLabel: String {
        guard snapshot.hasShadow else {
            return "Theme Tint: Disabled"
        }
        return snapshot.tintWithBoardTheme ? "Theme Tint: On" : "Theme Tint: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board drop shadow: \(snapshot.statusLabel)"]
        guard snapshot.hasShadow else {
            return parts[0]
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        if snapshot.tintWithBoardTheme {
            parts.append("Tinted with board theme")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Drop Shadow")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardDropShadowOption.allCases, id: \.self) { depth in
                    Button(action: { onSelectDepth?(depth) }) {
                        Text(depth.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.hasShadow)
                Button(action: { onToggleTintWithBoardTheme?() }) {
                    Text(themeTintButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.hasShadow)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardDropShadowPresetErrorBannerView: View {
    public let error: BoardDropShadowPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardDropShadowPresetError, onReset: (() -> Void)? = nil) {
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
