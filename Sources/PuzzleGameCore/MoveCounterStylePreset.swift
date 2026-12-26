import Foundation

public enum MoveCounterStyleOption: String, Codable, Equatable, Sendable, CaseIterable {
    case hidden
    case numeric
    case pill
    case progress

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .numeric:
            return "Numeric"
        case .pill:
            return "Pill"
        case .progress:
            return "Progress"
        }
    }

    public var showsLabelPrefix: Bool {
        switch self {
        case .pill, .progress:
            return true
        case .hidden, .numeric:
            return false
        }
    }
}

public struct MoveCounterStylePresetSnapshot: Codable, Equatable, Sendable {
    public let style: MoveCounterStyleOption
    public let showMovesPerMinute: Bool
    public let highlightLowMoves: Bool

    public init(
        style: MoveCounterStyleOption = .numeric,
        showMovesPerMinute: Bool = false,
        highlightLowMoves: Bool = true
    ) {
        self.style = style
        self.showMovesPerMinute = showMovesPerMinute
        self.highlightLowMoves = highlightLowMoves
    }

    public var isVisible: Bool {
        style != .hidden
    }

    public func formattedCounter(moveCount: Int) -> String {
        let clamped = max(0, moveCount)
        switch style {
        case .hidden:
            return ""
        case .numeric:
            return "\(clamped)"
        case .pill:
            return "Moves: \(clamped)"
        case .progress:
            return clamped == 1 ? "1 move" : "\(clamped) moves"
        }
    }

    public var statusLabel: String {
        guard isVisible else {
            return "Hidden"
        }
        var flags: [String] = []
        if showMovesPerMinute {
            flags.append("pace")
        }
        if highlightLowMoves {
            flags.append("low-alert")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum MoveCounterStylePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Move counter style settings could not be loaded."
        case .saveFailed:
            return "Move counter style settings could not be saved."
        }
    }
}

public protocol MoveCounterStylePresetStore {
    func load() throws -> MoveCounterStylePresetSnapshot
    func save(_ snapshot: MoveCounterStylePresetSnapshot) throws
    func clear()
}

public final class InMemoryMoveCounterStylePresetStore: MoveCounterStylePresetStore {
    private var snapshot: MoveCounterStylePresetSnapshot

    public init(initialSnapshot: MoveCounterStylePresetSnapshot = MoveCounterStylePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MoveCounterStylePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: MoveCounterStylePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MoveCounterStylePresetSnapshot()
    }
}

public final class UserDefaultsMoveCounterStylePresetStore: MoveCounterStylePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.move_counter_style_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MoveCounterStylePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MoveCounterStylePresetSnapshot()
        }
        do {
            return try decoder.decode(MoveCounterStylePresetSnapshot.self, from: data)
        } catch {
            throw MoveCounterStylePresetError.corruptedData
        }
    }

    public func save(_ snapshot: MoveCounterStylePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MoveCounterStylePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MoveCounterStylePresetController {
    private let store: MoveCounterStylePresetStore
    public private(set) var snapshot: MoveCounterStylePresetSnapshot
    public private(set) var lastError: MoveCounterStylePresetError?

    public init(store: MoveCounterStylePresetStore = InMemoryMoveCounterStylePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MoveCounterStylePresetError {
            self.snapshot = MoveCounterStylePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MoveCounterStylePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: MoveCounterStyleOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(MoveCounterStylePresetSnapshot(
            style: style,
            showMovesPerMinute: snapshot.showMovesPerMinute,
            highlightLowMoves: snapshot.highlightLowMoves
        ))
    }

    @discardableResult
    public func setShowMovesPerMinute(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.showMovesPerMinute != enabled else {
            return false
        }
        return persist(MoveCounterStylePresetSnapshot(
            style: snapshot.style,
            showMovesPerMinute: enabled,
            highlightLowMoves: snapshot.highlightLowMoves
        ))
    }

    @discardableResult
    public func setHighlightLowMoves(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.highlightLowMoves != enabled else {
            return false
        }
        return persist(MoveCounterStylePresetSnapshot(
            style: snapshot.style,
            showMovesPerMinute: snapshot.showMovesPerMinute,
            highlightLowMoves: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = MoveCounterStylePresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: MoveCounterStylePresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MoveCounterStylePresetError {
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
public enum MoveCounterStylePresetVisualState: Equatable, Sendable {
    case hidden
    case minimal
    case rich
}

@available(macOS 11.0, iOS 14.0, *)
public struct MoveCounterStylePresetCardView: View {
    public let snapshot: MoveCounterStylePresetSnapshot
    public let onSelectStyle: ((MoveCounterStyleOption) -> Void)?
    public let onToggleShowMovesPerMinute: (() -> Void)?
    public let onToggleHighlightLowMoves: (() -> Void)?

    public init(
        snapshot: MoveCounterStylePresetSnapshot,
        onSelectStyle: ((MoveCounterStyleOption) -> Void)? = nil,
        onToggleShowMovesPerMinute: (() -> Void)? = nil,
        onToggleHighlightLowMoves: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleShowMovesPerMinute = onToggleShowMovesPerMinute
        self.onToggleHighlightLowMoves = onToggleHighlightLowMoves
    }

    public var visualState: MoveCounterStylePresetVisualState {
        switch snapshot.style {
        case .hidden:
            return .hidden
        case .numeric:
            return .minimal
        case .pill, .progress:
            return .rich
        }
    }

    public var paceButtonLabel: String {
        guard snapshot.isVisible else {
            return "Pace: Disabled"
        }
        return snapshot.showMovesPerMinute ? "Pace: On" : "Pace: Off"
    }

    public var lowAlertButtonLabel: String {
        guard snapshot.isVisible else {
            return "Low Alert: Disabled"
        }
        return snapshot.highlightLowMoves ? "Low Alert: On" : "Low Alert: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Move counter style: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.showMovesPerMinute {
            parts.append("Moves per minute shown")
        }
        if snapshot.highlightLowMoves {
            parts.append("Low move alert enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Move Counter Style")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(MoveCounterStyleOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleShowMovesPerMinute?() }) {
                    Text(paceButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleHighlightLowMoves?() }) {
                    Text(lowAlertButtonLabel)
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
public struct MoveCounterStylePresetErrorBannerView: View {
    public let error: MoveCounterStylePresetError
    public let onReset: (() -> Void)?

    public init(error: MoveCounterStylePresetError, onReset: (() -> Void)? = nil) {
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
