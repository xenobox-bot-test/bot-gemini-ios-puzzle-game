import Foundation

public enum BoardCornerAccentStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case hairlineTicks
    case roundedBrackets
    case chamferedPlates

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .hairlineTicks:
            return "Hairline Ticks"
        case .roundedBrackets:
            return "Rounded Brackets"
        case .chamferedPlates:
            return "Chamfered Plates"
        }
    }

    public var baseOpacity: Double {
        switch self {
        case .none:
            return 0.0
        case .hairlineTicks:
            return 0.35
        case .roundedBrackets:
            return 0.6
        case .chamferedPlates:
            return 0.85
        }
    }
}

public struct BoardCornerAccentPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardCornerAccentStyle
    public let tintWithTheme: Bool
    public let emphasizeOnHighScore: Bool

    public init(
        style: BoardCornerAccentStyle = .roundedBrackets,
        tintWithTheme: Bool = true,
        emphasizeOnHighScore: Bool = false
    ) {
        self.style = style
        self.tintWithTheme = tintWithTheme
        self.emphasizeOnHighScore = emphasizeOnHighScore
    }

    public var isVisible: Bool {
        style != .none
    }

    public func effectiveOpacity(isHighScoreRun: Bool = false) -> Double {
        guard isVisible else {
            return 0.0
        }
        if emphasizeOnHighScore && isHighScoreRun {
            return min(1.0, style.baseOpacity + 0.15)
        }
        return style.baseOpacity
    }

    public var statusLabel: String {
        guard isVisible else {
            return "None"
        }
        var suffixes: [String] = []
        if tintWithTheme {
            suffixes.append("themed")
        }
        if emphasizeOnHighScore {
            suffixes.append("high-score-boost")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardCornerAccentPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board corner accent preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board corner accent preset changes. Please try again."
        }
    }
}

public protocol BoardCornerAccentPresetStore {
    func load() throws -> BoardCornerAccentPresetSnapshot
    func save(_ snapshot: BoardCornerAccentPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardCornerAccentPresetStore: BoardCornerAccentPresetStore {
    private var snapshot: BoardCornerAccentPresetSnapshot

    public init(initialSnapshot: BoardCornerAccentPresetSnapshot = BoardCornerAccentPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardCornerAccentPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardCornerAccentPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardCornerAccentPresetSnapshot()
    }
}

public final class UserDefaultsBoardCornerAccentPresetStore: BoardCornerAccentPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_corner_accent_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardCornerAccentPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardCornerAccentPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardCornerAccentPresetSnapshot.self, from: data)
        } catch {
            throw BoardCornerAccentPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardCornerAccentPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardCornerAccentPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardCornerAccentPresetController {
    private let store: BoardCornerAccentPresetStore
    public private(set) var snapshot: BoardCornerAccentPresetSnapshot
    public private(set) var lastError: BoardCornerAccentPresetError?

    public init(store: BoardCornerAccentPresetStore = InMemoryBoardCornerAccentPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardCornerAccentPresetError {
            self.snapshot = BoardCornerAccentPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardCornerAccentPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardCornerAccentStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardCornerAccentPresetSnapshot(
            style: style,
            tintWithTheme: snapshot.tintWithTheme,
            emphasizeOnHighScore: snapshot.emphasizeOnHighScore
        )
        return persist(next)
    }

    @discardableResult
    public func setTintWithTheme(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.tintWithTheme != enabled else {
            return false
        }
        let next = BoardCornerAccentPresetSnapshot(
            style: snapshot.style,
            tintWithTheme: enabled,
            emphasizeOnHighScore: snapshot.emphasizeOnHighScore
        )
        return persist(next)
    }

    @discardableResult
    public func setEmphasizeOnHighScore(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.emphasizeOnHighScore != enabled else {
            return false
        }
        let next = BoardCornerAccentPresetSnapshot(
            style: snapshot.style,
            tintWithTheme: snapshot.tintWithTheme,
            emphasizeOnHighScore: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardCornerAccentPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardCornerAccentPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardCornerAccentPresetError {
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

public enum BoardCornerAccentPresetVisualState: Equatable, Sendable {
    case hidden
    case subtle
    case expressive
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardCornerAccentPresetCardView: View {
    public let snapshot: BoardCornerAccentPresetSnapshot
    public let onSelectStyle: ((BoardCornerAccentStyle) -> Void)?
    public let onToggleTintWithTheme: (() -> Void)?
    public let onToggleEmphasizeOnHighScore: (() -> Void)?

    public init(
        snapshot: BoardCornerAccentPresetSnapshot,
        onSelectStyle: ((BoardCornerAccentStyle) -> Void)? = nil,
        onToggleTintWithTheme: (() -> Void)? = nil,
        onToggleEmphasizeOnHighScore: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleTintWithTheme = onToggleTintWithTheme
        self.onToggleEmphasizeOnHighScore = onToggleEmphasizeOnHighScore
    }

    public var visualState: BoardCornerAccentPresetVisualState {
        switch snapshot.style {
        case .none:
            return .hidden
        case .hairlineTicks:
            return .subtle
        case .roundedBrackets, .chamferedPlates:
            return .expressive
        }
    }

    public var themeTintButtonLabel: String {
        guard snapshot.isVisible else {
            return "Theme Tint: Disabled"
        }
        return snapshot.tintWithTheme ? "Theme Tint: On" : "Theme Tint: Off"
    }

    public var highScoreBoostButtonLabel: String {
        guard snapshot.isVisible else {
            return "High-Score Boost: Disabled"
        }
        return snapshot.emphasizeOnHighScore ? "High-Score Boost: On" : "High-Score Boost: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board corner accents: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.tintWithTheme {
            parts.append("Tinted with active theme")
        }
        if snapshot.emphasizeOnHighScore {
            parts.append("Emphasized on high-score runs")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Corner Accents")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardCornerAccentStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleTintWithTheme?() }) {
                    Text(themeTintButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleEmphasizeOnHighScore?() }) {
                    Text(highScoreBoostButtonLabel)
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
public struct BoardCornerAccentPresetErrorBannerView: View {
    public let error: BoardCornerAccentPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardCornerAccentPresetError, onReset: (() -> Void)? = nil) {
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
