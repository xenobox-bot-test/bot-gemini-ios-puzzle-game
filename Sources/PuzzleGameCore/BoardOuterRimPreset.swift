import Foundation

public enum BoardOuterRimStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case slim
    case beveled
    case framed

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .slim:
            return "Slim"
        case .beveled:
            return "Beveled"
        case .framed:
            return "Framed"
        }
    }

    public var widthPoints: Double {
        switch self {
        case .none:
            return 0.0
        case .slim:
            return 2.0
        case .beveled:
            return 4.0
        case .framed:
            return 6.5
        }
    }
}

public struct BoardOuterRimPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardOuterRimStyle
    public let scaleForCompactWidth: Bool
    public let accentuateInFocusMode: Bool

    public init(
        style: BoardOuterRimStyle = .slim,
        scaleForCompactWidth: Bool = true,
        accentuateInFocusMode: Bool = false
    ) {
        self.style = style
        self.scaleForCompactWidth = scaleForCompactWidth
        self.accentuateInFocusMode = accentuateInFocusMode
    }

    public var isVisible: Bool {
        style != .none
    }

    public func effectiveWidthPoints(isCompactWidth: Bool = false, isFocusMode: Bool = false) -> Double {
        guard isVisible else {
            return 0.0
        }
        var width = style.widthPoints
        if scaleForCompactWidth && isCompactWidth {
            width *= 0.75
        }
        if accentuateInFocusMode && isFocusMode {
            width += 1.0
        }
        return width
    }

    public var statusLabel: String {
        guard isVisible else {
            return "None"
        }
        var suffixes: [String] = []
        if scaleForCompactWidth {
            suffixes.append("compact-scale")
        }
        if accentuateInFocusMode {
            suffixes.append("focus-accent")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardOuterRimPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board outer rim preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board outer rim preset changes. Please try again."
        }
    }
}

public protocol BoardOuterRimPresetStore {
    func load() throws -> BoardOuterRimPresetSnapshot
    func save(_ snapshot: BoardOuterRimPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardOuterRimPresetStore: BoardOuterRimPresetStore {
    private var snapshot: BoardOuterRimPresetSnapshot

    public init(initialSnapshot: BoardOuterRimPresetSnapshot = BoardOuterRimPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardOuterRimPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardOuterRimPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardOuterRimPresetSnapshot()
    }
}

public final class UserDefaultsBoardOuterRimPresetStore: BoardOuterRimPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_outer_rim_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardOuterRimPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardOuterRimPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardOuterRimPresetSnapshot.self, from: data)
        } catch {
            throw BoardOuterRimPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardOuterRimPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardOuterRimPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardOuterRimPresetController {
    private let store: BoardOuterRimPresetStore
    public private(set) var snapshot: BoardOuterRimPresetSnapshot
    public private(set) var lastError: BoardOuterRimPresetError?

    public init(store: BoardOuterRimPresetStore = InMemoryBoardOuterRimPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardOuterRimPresetError {
            self.snapshot = BoardOuterRimPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardOuterRimPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardOuterRimStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardOuterRimPresetSnapshot(
            style: style,
            scaleForCompactWidth: snapshot.scaleForCompactWidth,
            accentuateInFocusMode: snapshot.accentuateInFocusMode
        )
        return persist(next)
    }

    @discardableResult
    public func setScaleForCompactWidth(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.scaleForCompactWidth != enabled else {
            return false
        }
        let next = BoardOuterRimPresetSnapshot(
            style: snapshot.style,
            scaleForCompactWidth: enabled,
            accentuateInFocusMode: snapshot.accentuateInFocusMode
        )
        return persist(next)
    }

    @discardableResult
    public func setAccentuateInFocusMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.accentuateInFocusMode != enabled else {
            return false
        }
        let next = BoardOuterRimPresetSnapshot(
            style: snapshot.style,
            scaleForCompactWidth: snapshot.scaleForCompactWidth,
            accentuateInFocusMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardOuterRimPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardOuterRimPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardOuterRimPresetError {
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

public enum BoardOuterRimPresetVisualState: Equatable, Sendable {
    case rimless
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardOuterRimPresetCardView: View {
    public let snapshot: BoardOuterRimPresetSnapshot
    public let onSelectStyle: ((BoardOuterRimStyle) -> Void)?
    public let onToggleScaleForCompactWidth: (() -> Void)?
    public let onToggleAccentuateInFocusMode: (() -> Void)?

    public init(
        snapshot: BoardOuterRimPresetSnapshot,
        onSelectStyle: ((BoardOuterRimStyle) -> Void)? = nil,
        onToggleScaleForCompactWidth: (() -> Void)? = nil,
        onToggleAccentuateInFocusMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleScaleForCompactWidth = onToggleScaleForCompactWidth
        self.onToggleAccentuateInFocusMode = onToggleAccentuateInFocusMode
    }

    public var visualState: BoardOuterRimPresetVisualState {
        switch snapshot.style {
        case .none:
            return .rimless
        case .slim:
            return .light
        case .beveled, .framed:
            return .pronounced
        }
    }

    public var compactScaleButtonLabel: String {
        guard snapshot.isVisible else {
            return "Compact Scale: Disabled"
        }
        return snapshot.scaleForCompactWidth ? "Compact Scale: On" : "Compact Scale: Off"
    }

    public var focusAccentButtonLabel: String {
        guard snapshot.isVisible else {
            return "Focus Accent: Disabled"
        }
        return snapshot.accentuateInFocusMode ? "Focus Accent: On" : "Focus Accent: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board outer rim: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.scaleForCompactWidth {
            parts.append("Scaled for compact width")
        }
        if snapshot.accentuateInFocusMode {
            parts.append("Accentuated in focus mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Outer Rim")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardOuterRimStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleScaleForCompactWidth?() }) {
                    Text(compactScaleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleAccentuateInFocusMode?() }) {
                    Text(focusAccentButtonLabel)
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
public struct BoardOuterRimPresetErrorBannerView: View {
    public let error: BoardOuterRimPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardOuterRimPresetError, onReset: (() -> Void)? = nil) {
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
