import Foundation

public enum BoardThemeAccentOption: String, Codable, Equatable, Sendable, CaseIterable {
    case amber
    case ocean
    case emerald
    case coral

    public var displayName: String {
        switch self {
        case .amber:
            return "Amber"
        case .ocean:
            return "Ocean"
        case .emerald:
            return "Emerald"
        case .coral:
            return "Coral"
        }
    }

    public var hexCode: String {
        switch self {
        case .amber:
            return "#F59E0B"
        case .ocean:
            return "#0EA5E9"
        case .emerald:
            return "#10B981"
        case .coral:
            return "#F43F5E"
        }
    }
}

public struct BoardThemeAccentPresetSnapshot: Codable, Equatable, Sendable {
    public let accent: BoardThemeAccentOption
    public let syncButtonsWithAccent: Bool
    public let boostContrastInDarkMode: Bool

    public init(
        accent: BoardThemeAccentOption = .amber,
        syncButtonsWithAccent: Bool = true,
        boostContrastInDarkMode: Bool = true
    ) {
        self.accent = accent
        self.syncButtonsWithAccent = syncButtonsWithAccent
        self.boostContrastInDarkMode = boostContrastInDarkMode
    }

    public func effectiveAccentHex(isDarkMode: Bool = false) -> String {
        if boostContrastInDarkMode && isDarkMode {
            switch accent {
            case .amber:
                return "#FBBF24"
            case .ocean:
                return "#38BDF8"
            case .emerald:
                return "#34D399"
            case .coral:
                return "#FB7185"
            }
        }
        return accent.hexCode
    }

    public var statusLabel: String {
        var flags: [String] = []
        if syncButtonsWithAccent {
            flags.append("buttons")
        }
        if boostContrastInDarkMode {
            flags.append("dark-boost")
        }
        guard !flags.isEmpty else {
            return accent.displayName
        }
        return "\(accent.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum BoardThemeAccentPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board theme accent settings could not be loaded."
        case .saveFailed:
            return "Board theme accent settings could not be saved."
        }
    }
}

public protocol BoardThemeAccentPresetStore {
    func load() throws -> BoardThemeAccentPresetSnapshot
    func save(_ snapshot: BoardThemeAccentPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardThemeAccentPresetStore: BoardThemeAccentPresetStore {
    private var snapshot: BoardThemeAccentPresetSnapshot

    public init(initialSnapshot: BoardThemeAccentPresetSnapshot = BoardThemeAccentPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardThemeAccentPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardThemeAccentPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardThemeAccentPresetSnapshot()
    }
}

public final class UserDefaultsBoardThemeAccentPresetStore: BoardThemeAccentPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_theme_accent_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardThemeAccentPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardThemeAccentPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardThemeAccentPresetSnapshot.self, from: data)
        } catch {
            throw BoardThemeAccentPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardThemeAccentPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardThemeAccentPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardThemeAccentPresetController {
    private let store: BoardThemeAccentPresetStore
    public private(set) var snapshot: BoardThemeAccentPresetSnapshot
    public private(set) var lastError: BoardThemeAccentPresetError?

    public init(store: BoardThemeAccentPresetStore = InMemoryBoardThemeAccentPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardThemeAccentPresetError {
            self.snapshot = BoardThemeAccentPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardThemeAccentPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectAccent(_ accent: BoardThemeAccentOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.accent != accent else {
            return false
        }
        return persist(BoardThemeAccentPresetSnapshot(
            accent: accent,
            syncButtonsWithAccent: snapshot.syncButtonsWithAccent,
            boostContrastInDarkMode: snapshot.boostContrastInDarkMode
        ))
    }

    @discardableResult
    public func setSyncButtonsWithAccent(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.syncButtonsWithAccent != enabled else {
            return false
        }
        return persist(BoardThemeAccentPresetSnapshot(
            accent: snapshot.accent,
            syncButtonsWithAccent: enabled,
            boostContrastInDarkMode: snapshot.boostContrastInDarkMode
        ))
    }

    @discardableResult
    public func setBoostContrastInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.boostContrastInDarkMode != enabled else {
            return false
        }
        return persist(BoardThemeAccentPresetSnapshot(
            accent: snapshot.accent,
            syncButtonsWithAccent: snapshot.syncButtonsWithAccent,
            boostContrastInDarkMode: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardThemeAccentPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardThemeAccentPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardThemeAccentPresetError {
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
public enum BoardThemeAccentPresetVisualState: Equatable, Sendable {
    case warm
    case cool
    case vibrant
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardThemeAccentPresetCardView: View {
    public let snapshot: BoardThemeAccentPresetSnapshot
    public let onSelectAccent: ((BoardThemeAccentOption) -> Void)?
    public let onToggleSyncButtonsWithAccent: (() -> Void)?
    public let onToggleBoostContrastInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardThemeAccentPresetSnapshot,
        onSelectAccent: ((BoardThemeAccentOption) -> Void)? = nil,
        onToggleSyncButtonsWithAccent: (() -> Void)? = nil,
        onToggleBoostContrastInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectAccent = onSelectAccent
        self.onToggleSyncButtonsWithAccent = onToggleSyncButtonsWithAccent
        self.onToggleBoostContrastInDarkMode = onToggleBoostContrastInDarkMode
    }

    public var visualState: BoardThemeAccentPresetVisualState {
        switch snapshot.accent {
        case .amber:
            return .warm
        case .ocean, .emerald:
            return .cool
        case .coral:
            return .vibrant
        }
    }

    public var accessibilitySummary: String {
        var parts = ["Board theme accent: \(snapshot.statusLabel)"]
        if snapshot.syncButtonsWithAccent {
            parts.append("Buttons synced with accent")
        }
        if snapshot.boostContrastInDarkMode {
            parts.append("Dark mode contrast boosted")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Theme Accent")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardThemeAccentOption.allCases, id: \.self) { accent in
                    Button(action: { onSelectAccent?(accent) }) {
                        Text(accent.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleSyncButtonsWithAccent?() }) {
                    Text(snapshot.syncButtonsWithAccent ? "Sync Buttons: On" : "Sync Buttons: Off")
                        .font(.caption)
                }
                Button(action: { onToggleBoostContrastInDarkMode?() }) {
                    Text(snapshot.boostContrastInDarkMode ? "Dark Boost: On" : "Dark Boost: Off")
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
public struct BoardThemeAccentPresetErrorBannerView: View {
    public let error: BoardThemeAccentPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardThemeAccentPresetError, onReset: (() -> Void)? = nil) {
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
