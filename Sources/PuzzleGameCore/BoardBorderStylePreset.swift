import Foundation

public enum BoardBorderStyleOption: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case hairline
    case doubleFrame
    case bevel

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .hairline:
            return "Hairline"
        case .doubleFrame:
            return "Double Frame"
        case .bevel:
            return "Bevel"
        }
    }

    public var strokeWidthPoints: Double {
        switch self {
        case .none:
            return 0.0
        case .hairline:
            return 1.0
        case .doubleFrame:
            return 2.5
        case .bevel:
            return 4.0
        }
    }
}

public struct BoardBorderStylePresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardBorderStyleOption
    public let adaptToHighContrast: Bool
    public let matchBoardThemeTint: Bool

    public init(
        style: BoardBorderStyleOption = .hairline,
        adaptToHighContrast: Bool = true,
        matchBoardThemeTint: Bool = true
    ) {
        self.style = style
        self.adaptToHighContrast = adaptToHighContrast
        self.matchBoardThemeTint = matchBoardThemeTint
    }

    public var isVisible: Bool {
        style != .none
    }

    public func effectiveStrokeWidth(isHighContrast: Bool = false) -> Double {
        guard isVisible else {
            return 0.0
        }
        let base = style.strokeWidthPoints
        if adaptToHighContrast && isHighContrast {
            return base + 1.0
        }
        return base
    }

    public var statusLabel: String {
        guard isVisible else {
            return "None"
        }
        var flags: [String] = []
        if adaptToHighContrast {
            flags.append("high-contrast")
        }
        if matchBoardThemeTint {
            flags.append("theme-tint")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum BoardBorderStylePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board border style settings could not be loaded."
        case .saveFailed:
            return "Board border style settings could not be saved."
        }
    }
}

public protocol BoardBorderStylePresetStore {
    func load() throws -> BoardBorderStylePresetSnapshot
    func save(_ snapshot: BoardBorderStylePresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardBorderStylePresetStore: BoardBorderStylePresetStore {
    private var snapshot: BoardBorderStylePresetSnapshot

    public init(initialSnapshot: BoardBorderStylePresetSnapshot = BoardBorderStylePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardBorderStylePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardBorderStylePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardBorderStylePresetSnapshot()
    }
}

public final class UserDefaultsBoardBorderStylePresetStore: BoardBorderStylePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_border_style_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardBorderStylePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardBorderStylePresetSnapshot()
        }
        do {
            return try decoder.decode(BoardBorderStylePresetSnapshot.self, from: data)
        } catch {
            throw BoardBorderStylePresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardBorderStylePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardBorderStylePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardBorderStylePresetController {
    private let store: BoardBorderStylePresetStore
    public private(set) var snapshot: BoardBorderStylePresetSnapshot
    public private(set) var lastError: BoardBorderStylePresetError?

    public init(store: BoardBorderStylePresetStore = InMemoryBoardBorderStylePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardBorderStylePresetError {
            self.snapshot = BoardBorderStylePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardBorderStylePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardBorderStyleOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(BoardBorderStylePresetSnapshot(
            style: style,
            adaptToHighContrast: snapshot.adaptToHighContrast,
            matchBoardThemeTint: snapshot.matchBoardThemeTint
        ))
    }

    @discardableResult
    public func setAdaptToHighContrast(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.adaptToHighContrast != enabled else {
            return false
        }
        return persist(BoardBorderStylePresetSnapshot(
            style: snapshot.style,
            adaptToHighContrast: enabled,
            matchBoardThemeTint: snapshot.matchBoardThemeTint
        ))
    }

    @discardableResult
    public func setMatchBoardThemeTint(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.matchBoardThemeTint != enabled else {
            return false
        }
        return persist(BoardBorderStylePresetSnapshot(
            style: snapshot.style,
            adaptToHighContrast: snapshot.adaptToHighContrast,
            matchBoardThemeTint: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardBorderStylePresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardBorderStylePresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardBorderStylePresetError {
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
public enum BoardBorderStylePresetVisualState: Equatable, Sendable {
    case hidden
    case crisp
    case bold
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardBorderStylePresetCardView: View {
    public let snapshot: BoardBorderStylePresetSnapshot
    public let onSelectStyle: ((BoardBorderStyleOption) -> Void)?
    public let onToggleAdaptToHighContrast: (() -> Void)?
    public let onToggleMatchBoardThemeTint: (() -> Void)?

    public init(
        snapshot: BoardBorderStylePresetSnapshot,
        onSelectStyle: ((BoardBorderStyleOption) -> Void)? = nil,
        onToggleAdaptToHighContrast: (() -> Void)? = nil,
        onToggleMatchBoardThemeTint: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleAdaptToHighContrast = onToggleAdaptToHighContrast
        self.onToggleMatchBoardThemeTint = onToggleMatchBoardThemeTint
    }

    public var visualState: BoardBorderStylePresetVisualState {
        switch snapshot.style {
        case .none:
            return .hidden
        case .hairline:
            return .crisp
        case .doubleFrame, .bevel:
            return .bold
        }
    }

    public var highContrastButtonLabel: String {
        guard snapshot.isVisible else {
            return "High Contrast: Disabled"
        }
        return snapshot.adaptToHighContrast ? "High Contrast: On" : "High Contrast: Off"
    }

    public var themeTintButtonLabel: String {
        guard snapshot.isVisible else {
            return "Theme Tint: Disabled"
        }
        return snapshot.matchBoardThemeTint ? "Theme Tint: On" : "Theme Tint: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board border style: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.adaptToHighContrast {
            parts.append("High contrast stroke enabled")
        }
        if snapshot.matchBoardThemeTint {
            parts.append("Theme tint matched")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Border Style")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardBorderStyleOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleAdaptToHighContrast?() }) {
                    Text(highContrastButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleMatchBoardThemeTint?() }) {
                    Text(themeTintButtonLabel)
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
public struct BoardBorderStylePresetErrorBannerView: View {
    public let error: BoardBorderStylePresetError
    public let onReset: (() -> Void)?

    public init(error: BoardBorderStylePresetError, onReset: (() -> Void)? = nil) {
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
