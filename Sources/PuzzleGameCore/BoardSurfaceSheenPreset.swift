import Foundation

public enum BoardSurfaceSheenStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case matte
    case satin
    case gloss

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .matte:
            return "Matte"
        case .satin:
            return "Satin"
        case .gloss:
            return "Gloss"
        }
    }

    public var surfaceSheenOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .matte:
            return 0.06
        case .satin:
            return 0.14
        case .gloss:
            return 0.24
        }
    }
}

public struct BoardSurfaceSheenPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardSurfaceSheenStyle
    public let shiftWithTheme: Bool
    public let dimInLowPowerMode: Bool

    public init(
        style: BoardSurfaceSheenStyle = .matte,
        shiftWithTheme: Bool = true,
        dimInLowPowerMode: Bool = true
    ) {
        self.style = style
        self.shiftWithTheme = shiftWithTheme
        self.dimInLowPowerMode = dimInLowPowerMode
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveSurfaceSheenOpacity(isWarmTheme: Bool = false, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.surfaceSheenOpacity
        if shiftWithTheme && isWarmTheme {
            value *= 1.15
        }
        if dimInLowPowerMode && isLowPowerMode {
            value *= 0.55
        }
        return min(max(value, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if shiftWithTheme {
            suffixes.append("theme-shift")
        }
        if dimInLowPowerMode {
            suffixes.append("power-dim")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardSurfaceSheenPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board surface sheen preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board surface sheen preset changes. Please try again."
        }
    }
}

public protocol BoardSurfaceSheenPresetStore {
    func load() throws -> BoardSurfaceSheenPresetSnapshot
    func save(_ snapshot: BoardSurfaceSheenPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardSurfaceSheenPresetStore: BoardSurfaceSheenPresetStore {
    private var snapshot: BoardSurfaceSheenPresetSnapshot

    public init(initialSnapshot: BoardSurfaceSheenPresetSnapshot = BoardSurfaceSheenPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardSurfaceSheenPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardSurfaceSheenPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardSurfaceSheenPresetSnapshot()
    }
}

public final class UserDefaultsBoardSurfaceSheenPresetStore: BoardSurfaceSheenPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_surface_sheen_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardSurfaceSheenPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardSurfaceSheenPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardSurfaceSheenPresetSnapshot.self, from: data)
        } catch {
            throw BoardSurfaceSheenPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardSurfaceSheenPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardSurfaceSheenPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardSurfaceSheenPresetController {
    private let store: BoardSurfaceSheenPresetStore
    public private(set) var snapshot: BoardSurfaceSheenPresetSnapshot
    public private(set) var lastError: BoardSurfaceSheenPresetError?

    public init(store: BoardSurfaceSheenPresetStore = InMemoryBoardSurfaceSheenPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardSurfaceSheenPresetError {
            self.snapshot = BoardSurfaceSheenPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardSurfaceSheenPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardSurfaceSheenStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardSurfaceSheenPresetSnapshot(
            style: style,
            shiftWithTheme: snapshot.shiftWithTheme,
            dimInLowPowerMode: snapshot.dimInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setShiftWithTheme(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.shiftWithTheme != enabled else {
            return false
        }
        let next = BoardSurfaceSheenPresetSnapshot(
            style: snapshot.style,
            shiftWithTheme: enabled,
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
        let next = BoardSurfaceSheenPresetSnapshot(
            style: snapshot.style,
            shiftWithTheme: snapshot.shiftWithTheme,
            dimInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardSurfaceSheenPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardSurfaceSheenPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardSurfaceSheenPresetError {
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

public enum BoardSurfaceSheenPresetVisualState: Equatable, Sendable {
    case off
    case light
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardSurfaceSheenPresetCardView: View {
    public let snapshot: BoardSurfaceSheenPresetSnapshot
    public let onSelectStyle: ((BoardSurfaceSheenStyle) -> Void)?
    public let onToggleShiftWithTheme: (() -> Void)?
    public let onToggleDimInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardSurfaceSheenPresetSnapshot,
        onSelectStyle: ((BoardSurfaceSheenStyle) -> Void)? = nil,
        onToggleShiftWithTheme: (() -> Void)? = nil,
        onToggleDimInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleShiftWithTheme = onToggleShiftWithTheme
        self.onToggleDimInLowPowerMode = onToggleDimInLowPowerMode
    }

    public var visualState: BoardSurfaceSheenPresetVisualState {
        switch snapshot.style {
        case .off:
            return .off
        case .matte:
            return .light
        case .satin, .gloss:
            return .pronounced
        }
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Theme Shift: Disabled"
        }
        return snapshot.shiftWithTheme ? "Theme Shift: On" : "Theme Shift: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Dim: Disabled"
        }
        return snapshot.dimInLowPowerMode ? "Power Dim: On" : "Power Dim: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board surface sheen: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.shiftWithTheme {
            parts.append("Shifted with active theme")
        }
        if snapshot.dimInLowPowerMode {
            parts.append("Dimmed in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Surface Sheen")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardSurfaceSheenStyle.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleShiftWithTheme?() }) {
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
public struct BoardSurfaceSheenPresetErrorBannerView: View {
    public let error: BoardSurfaceSheenPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardSurfaceSheenPresetError, onReset: (() -> Void)? = nil) {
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
