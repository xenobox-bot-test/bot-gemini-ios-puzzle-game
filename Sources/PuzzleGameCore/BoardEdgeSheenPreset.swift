import Foundation

public enum BoardEdgeSheenStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case satin
    case bright

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .satin:
            return "Satin"
        case .bright:
            return "Bright"
        }
    }

    public var sheenOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .subtle:
            return 0.06
        case .satin:
            return 0.14
        case .bright:
            return 0.24
        }
    }
}

public struct BoardEdgeSheenPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardEdgeSheenStyle
    public let softenInDarkMode: Bool
    public let boostOnCombo: Bool

    public init(
        style: BoardEdgeSheenStyle = .subtle,
        softenInDarkMode: Bool = true,
        boostOnCombo: Bool = true
    ) {
        self.style = style
        self.softenInDarkMode = softenInDarkMode
        self.boostOnCombo = boostOnCombo
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveEdgeSheenOpacity(isDarkMode: Bool = false, comboCount: Int = 0) -> Double {
        guard isEnabled else {
            return 0.0
        }
        var value = style.sheenOpacity
        if softenInDarkMode && isDarkMode {
            value *= 0.65
        }
        if boostOnCombo && comboCount >= 3 {
            value *= 1.2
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
        if boostOnCombo {
            suffixes.append("combo-boost")
        }
        guard !suffixes.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardEdgeSheenPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board edge sheen preset data could not be loaded."
        case .saveFailed:
            return "Board edge sheen preset data could not be saved."
        }
    }
}

public protocol BoardEdgeSheenPresetStore {
    func load() throws -> BoardEdgeSheenPresetSnapshot
    func save(_ snapshot: BoardEdgeSheenPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardEdgeSheenPresetStore: BoardEdgeSheenPresetStore {
    private var snapshot: BoardEdgeSheenPresetSnapshot

    public init(initialSnapshot: BoardEdgeSheenPresetSnapshot = BoardEdgeSheenPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardEdgeSheenPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardEdgeSheenPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardEdgeSheenPresetSnapshot()
    }
}

public final class UserDefaultsBoardEdgeSheenPresetStore: BoardEdgeSheenPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_edge_sheen_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardEdgeSheenPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardEdgeSheenPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardEdgeSheenPresetSnapshot.self, from: data)
        } catch {
            throw BoardEdgeSheenPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardEdgeSheenPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardEdgeSheenPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardEdgeSheenPresetController {
    private let store: BoardEdgeSheenPresetStore
    public private(set) var snapshot: BoardEdgeSheenPresetSnapshot
    public private(set) var lastError: BoardEdgeSheenPresetError?

    public init(store: BoardEdgeSheenPresetStore = InMemoryBoardEdgeSheenPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardEdgeSheenPresetError {
            self.snapshot = BoardEdgeSheenPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardEdgeSheenPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardEdgeSheenStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardEdgeSheenPresetSnapshot(
            style: style,
            softenInDarkMode: snapshot.softenInDarkMode,
            boostOnCombo: snapshot.boostOnCombo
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
        let next = BoardEdgeSheenPresetSnapshot(
            style: snapshot.style,
            softenInDarkMode: enabled,
            boostOnCombo: snapshot.boostOnCombo
        )
        return persist(next)
    }

    @discardableResult
    public func setBoostOnCombo(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.boostOnCombo != enabled else {
            return false
        }
        let next = BoardEdgeSheenPresetSnapshot(
            style: snapshot.style,
            softenInDarkMode: snapshot.softenInDarkMode,
            boostOnCombo: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardEdgeSheenPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardEdgeSheenPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardEdgeSheenPresetError {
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
public enum BoardEdgeSheenPresetVisualState: Equatable, Sendable {
    case off
    case gentle
    case vibrant
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardEdgeSheenPresetCardView: View {
    public let snapshot: BoardEdgeSheenPresetSnapshot
    public let onSelectStyle: ((BoardEdgeSheenStyle) -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?
    public let onToggleBoostOnCombo: (() -> Void)?

    public init(
        snapshot: BoardEdgeSheenPresetSnapshot,
        onSelectStyle: ((BoardEdgeSheenStyle) -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil,
        onToggleBoostOnCombo: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
        self.onToggleBoostOnCombo = onToggleBoostOnCombo
    }

    public var visualState: BoardEdgeSheenPresetVisualState {
        guard snapshot.isEnabled else {
            return .off
        }
        if snapshot.style == .bright {
            return .vibrant
        }
        return .gentle
    }

    public var firstToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soften: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soften: On" : "Dark Soften: Off"
    }

    public var secondToggleButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Combo Boost: Disabled"
        }
        return snapshot.boostOnCombo ? "Combo Boost: On" : "Combo Boost: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board edge sheen: \(snapshot.statusLabel)"]
        if snapshot.isEnabled && snapshot.softenInDarkMode {
            parts.append("Dark soften enabled")
        }
        if snapshot.isEnabled && snapshot.boostOnCombo {
            parts.append("Combo boost enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Edge Sheen")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardEdgeSheenStyle.allCases, id: \.self) { style in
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
                Button(action: { onToggleBoostOnCombo?() }) {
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
public struct BoardEdgeSheenPresetErrorBannerView: View {
    public let error: BoardEdgeSheenPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardEdgeSheenPresetError, onReset: (() -> Void)? = nil) {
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
