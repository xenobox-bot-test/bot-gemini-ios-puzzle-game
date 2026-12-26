import Foundation

public enum BoardSurfaceTintStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case whisper
    case cool
    case warm

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .whisper:
            return "Whisper"
        case .cool:
            return "Cool"
        case .warm:
            return "Warm"
        }
    }

    public var tintOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .whisper:
            return 0.05
        case .cool:
            return 0.12
        case .warm:
            return 0.22
        }
    }
}

public struct BoardSurfaceTintPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardSurfaceTintStyle
    public let softenInDarkMode: Bool
    public let matchAccentColor: Bool

    public init(
        style: BoardSurfaceTintStyle = .whisper,
        softenInDarkMode: Bool = true,
        matchAccentColor: Bool = true
    ) {
        self.style = style
        self.softenInDarkMode = softenInDarkMode
        self.matchAccentColor = matchAccentColor
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveSurfaceTintOpacity(isDarkMode: Bool = false, hasAccent: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.tintOpacity
        if softenInDarkMode && isDarkMode {
            value *= 0.65
        }
        if matchAccentColor && hasAccent {
            value *= 1.15
        }
        return min(1.0, max(0.0, value))
    }

    public var statusLabel: String {
        guard isEnabled else {
            return style.displayName
        }
        var suffixes: [String] = []
        if softenInDarkMode {
            suffixes.append("dark-soften")
        }
        if matchAccentColor {
            suffixes.append("accent-match")
        }
        guard !suffixes.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardSurfaceTintPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board surface tint preset data could not be loaded."
        case .saveFailed:
            return "Board surface tint preset data could not be saved."
        }
    }
}

public protocol BoardSurfaceTintPresetStore {
    func load() throws -> BoardSurfaceTintPresetSnapshot
    func save(_ snapshot: BoardSurfaceTintPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardSurfaceTintPresetStore: BoardSurfaceTintPresetStore {
    private var snapshot: BoardSurfaceTintPresetSnapshot

    public init(initialSnapshot: BoardSurfaceTintPresetSnapshot = BoardSurfaceTintPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardSurfaceTintPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardSurfaceTintPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardSurfaceTintPresetSnapshot()
    }
}

public final class UserDefaultsBoardSurfaceTintPresetStore: BoardSurfaceTintPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_surface_tint_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardSurfaceTintPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardSurfaceTintPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardSurfaceTintPresetSnapshot.self, from: data)
        } catch {
            throw BoardSurfaceTintPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardSurfaceTintPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardSurfaceTintPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardSurfaceTintPresetController {
    private let store: BoardSurfaceTintPresetStore
    public private(set) var snapshot: BoardSurfaceTintPresetSnapshot
    public private(set) var lastError: BoardSurfaceTintPresetError?

    public init(store: BoardSurfaceTintPresetStore = InMemoryBoardSurfaceTintPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardSurfaceTintPresetError {
            self.snapshot = BoardSurfaceTintPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardSurfaceTintPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardSurfaceTintStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardSurfaceTintPresetSnapshot(
            style: style,
            softenInDarkMode: snapshot.softenInDarkMode,
            matchAccentColor: snapshot.matchAccentColor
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
        let next = BoardSurfaceTintPresetSnapshot(
            style: snapshot.style,
            softenInDarkMode: enabled,
            matchAccentColor: snapshot.matchAccentColor
        )
        return persist(next)
    }

    @discardableResult
    public func setMatchAccentColor(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.matchAccentColor != enabled else {
            return false
        }
        let next = BoardSurfaceTintPresetSnapshot(
            style: snapshot.style,
            softenInDarkMode: snapshot.softenInDarkMode,
            matchAccentColor: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardSurfaceTintPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardSurfaceTintPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardSurfaceTintPresetError {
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
public enum BoardSurfaceTintPresetVisualState: Equatable, Sendable {
    case off
    case light
    case warm
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardSurfaceTintPresetCardView: View {
    public let snapshot: BoardSurfaceTintPresetSnapshot
    public let onSelectStyle: ((BoardSurfaceTintStyle) -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?
    public let onToggleMatchAccentColor: (() -> Void)?

    public init(
        snapshot: BoardSurfaceTintPresetSnapshot,
        onSelectStyle: ((BoardSurfaceTintStyle) -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil,
        onToggleMatchAccentColor: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
        self.onToggleMatchAccentColor = onToggleMatchAccentColor
    }

    public var visualState: BoardSurfaceTintPresetVisualState {
        guard snapshot.isEnabled else {
            return .off
        }
        if snapshot.style == .warm {
            return .warm
        }
        return .light
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soften: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soften: On" : "Dark Soften: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Accent Match: Disabled"
        }
        return snapshot.matchAccentColor ? "Accent Match: On" : "Accent Match: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board surface tint: \(snapshot.statusLabel)"]
        if snapshot.isEnabled && snapshot.softenInDarkMode {
            parts.append("Dark soften enabled")
        }
        if snapshot.isEnabled && snapshot.matchAccentColor {
            parts.append("Accent match enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Surface Tint")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardSurfaceTintStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(firstToggleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleMatchAccentColor?() }) {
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
public struct BoardSurfaceTintPresetErrorBannerView: View {
    public let error: BoardSurfaceTintPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardSurfaceTintPresetError, onReset: (() -> Void)? = nil) {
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
