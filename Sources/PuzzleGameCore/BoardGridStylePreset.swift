import Foundation

public enum BoardGridStyleOption: String, Codable, Equatable, Sendable, CaseIterable {
    case clean
    case dotted
    case dashed
    case accented

    public var displayName: String {
        switch self {
        case .clean:
            return "Clean"
        case .dotted:
            return "Dotted"
        case .dashed:
            return "Dashed"
        case .accented:
            return "Accented"
        }
    }

    public var baseLineWidthPoints: Double {
        switch self {
        case .clean:
            return 0.0
        case .dotted:
            return 1.0
        case .dashed:
            return 1.5
        case .accented:
            return 2.0
        }
    }
}

public struct BoardGridStylePresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardGridStyleOption
    public let scaleWithBoardSize: Bool
    public let boostContrastInDarkMode: Bool

    public init(
        style: BoardGridStyleOption = .clean,
        scaleWithBoardSize: Bool = true,
        boostContrastInDarkMode: Bool = true
    ) {
        self.style = style
        self.scaleWithBoardSize = scaleWithBoardSize
        self.boostContrastInDarkMode = boostContrastInDarkMode
    }

    public var isStyled: Bool {
        style != .clean
    }

    public func effectiveLineWidthPoints(
        forBoardDimension dimension: Int = 4,
        isDarkMode: Bool = false
    ) -> Double {
        guard isStyled else {
            return 0.0
        }
        var width = style.baseLineWidthPoints
        if scaleWithBoardSize {
            if dimension >= 6 {
                width *= 0.8
            } else if dimension <= 3 {
                width *= 1.2
            }
        }
        if boostContrastInDarkMode && isDarkMode {
            width *= 1.15
        }
        return width
    }

    public var statusLabel: String {
        guard isStyled else {
            return "Clean"
        }
        var flags: [String] = []
        if scaleWithBoardSize {
            flags.append("scaled")
        }
        if boostContrastInDarkMode {
            flags.append("dark-boost")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum BoardGridStylePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board grid style settings could not be loaded."
        case .saveFailed:
            return "Board grid style settings could not be saved."
        }
    }
}

public protocol BoardGridStylePresetStore {
    func load() throws -> BoardGridStylePresetSnapshot
    func save(_ snapshot: BoardGridStylePresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardGridStylePresetStore: BoardGridStylePresetStore {
    private var snapshot: BoardGridStylePresetSnapshot

    public init(initialSnapshot: BoardGridStylePresetSnapshot = BoardGridStylePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardGridStylePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardGridStylePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardGridStylePresetSnapshot()
    }
}

public final class UserDefaultsBoardGridStylePresetStore: BoardGridStylePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_grid_style_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardGridStylePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardGridStylePresetSnapshot()
        }
        do {
            return try decoder.decode(BoardGridStylePresetSnapshot.self, from: data)
        } catch {
            throw BoardGridStylePresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardGridStylePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardGridStylePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardGridStylePresetController {
    private let store: BoardGridStylePresetStore
    public private(set) var snapshot: BoardGridStylePresetSnapshot
    public private(set) var lastError: BoardGridStylePresetError?

    public init(store: BoardGridStylePresetStore = InMemoryBoardGridStylePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardGridStylePresetError {
            self.snapshot = BoardGridStylePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardGridStylePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardGridStyleOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(BoardGridStylePresetSnapshot(
            style: style,
            scaleWithBoardSize: snapshot.scaleWithBoardSize,
            boostContrastInDarkMode: snapshot.boostContrastInDarkMode
        ))
    }

    @discardableResult
    public func setScaleWithBoardSize(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isStyled else {
            return false
        }
        guard snapshot.scaleWithBoardSize != enabled else {
            return false
        }
        return persist(BoardGridStylePresetSnapshot(
            style: snapshot.style,
            scaleWithBoardSize: enabled,
            boostContrastInDarkMode: snapshot.boostContrastInDarkMode
        ))
    }

    @discardableResult
    public func setBoostContrastInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isStyled else {
            return false
        }
        guard snapshot.boostContrastInDarkMode != enabled else {
            return false
        }
        return persist(BoardGridStylePresetSnapshot(
            style: snapshot.style,
            scaleWithBoardSize: snapshot.scaleWithBoardSize,
            boostContrastInDarkMode: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardGridStylePresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardGridStylePresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardGridStylePresetError {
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
public enum BoardGridStylePresetVisualState: Equatable, Sendable {
    case minimal
    case patterned
    case bold
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardGridStylePresetCardView: View {
    public let snapshot: BoardGridStylePresetSnapshot
    public let onSelectStyle: ((BoardGridStyleOption) -> Void)?
    public let onToggleScaleWithBoardSize: (() -> Void)?
    public let onToggleBoostContrastInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardGridStylePresetSnapshot,
        onSelectStyle: ((BoardGridStyleOption) -> Void)? = nil,
        onToggleScaleWithBoardSize: (() -> Void)? = nil,
        onToggleBoostContrastInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleScaleWithBoardSize = onToggleScaleWithBoardSize
        self.onToggleBoostContrastInDarkMode = onToggleBoostContrastInDarkMode
    }

    public var visualState: BoardGridStylePresetVisualState {
        switch snapshot.style {
        case .clean:
            return .minimal
        case .dotted, .dashed:
            return .patterned
        case .accented:
            return .bold
        }
    }

    public var scaleButtonLabel: String {
        guard snapshot.isStyled else {
            return "Size Scale: Disabled"
        }
        return snapshot.scaleWithBoardSize ? "Size Scale: On" : "Size Scale: Off"
    }

    public var darkBoostButtonLabel: String {
        guard snapshot.isStyled else {
            return "Dark Boost: Disabled"
        }
        return snapshot.boostContrastInDarkMode ? "Dark Boost: On" : "Dark Boost: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board grid style: \(snapshot.statusLabel)"]
        guard snapshot.isStyled else {
            return parts[0]
        }
        if snapshot.scaleWithBoardSize {
            parts.append("Scaled for board size")
        }
        if snapshot.boostContrastInDarkMode {
            parts.append("Dark mode contrast boost enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Grid Style")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardGridStyleOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleScaleWithBoardSize?() }) {
                    Text(scaleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isStyled)
                Button(action: { onToggleBoostContrastInDarkMode?() }) {
                    Text(darkBoostButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isStyled)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardGridStylePresetErrorBannerView: View {
    public let error: BoardGridStylePresetError
    public let onReset: (() -> Void)?

    public init(error: BoardGridStylePresetError, onReset: (() -> Void)? = nil) {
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
