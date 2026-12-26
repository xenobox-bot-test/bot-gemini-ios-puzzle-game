import Foundation

public enum BoardContrastLevel: String, Codable, Equatable, Sendable, CaseIterable {
    case standard
    case high
    case ultra

    public var displayName: String {
        switch self {
        case .standard:
            return "Standard"
        case .high:
            return "High"
        case .ultra:
            return "Ultra"
        }
    }

    public var borderOpacity: Double {
        switch self {
        case .standard:
            return 0.15
        case .high:
            return 0.45
        case .ultra:
            return 0.85
        }
    }
}

public struct BoardContrastPresetSnapshot: Codable, Equatable, Sendable {
    public let level: BoardContrastLevel
    public let boldTileLabels: Bool
    public let outlineEmptyCells: Bool

    public init(
        level: BoardContrastLevel = .standard,
        boldTileLabels: Bool = false,
        outlineEmptyCells: Bool = false
    ) {
        self.level = level
        self.boldTileLabels = boldTileLabels
        self.outlineEmptyCells = outlineEmptyCells
    }

    public var statusLabel: String {
        let base = "\(level.displayName) contrast"
        var modifiers: [String] = []
        if boldTileLabels {
            modifiers.append("bold")
        }
        if outlineEmptyCells {
            modifiers.append("outlines")
        }
        guard !modifiers.isEmpty else {
            return base
        }
        return "\(level.displayName) (\(modifiers.joined(separator: ", ")))"
    }
}

public enum BoardContrastPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board contrast preset data could not be loaded."
        case .saveFailed:
            return "Board contrast preset data could not be saved."
        }
    }
}

public protocol BoardContrastPresetStore {
    func load() throws -> BoardContrastPresetSnapshot
    func save(_ snapshot: BoardContrastPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardContrastPresetStore: BoardContrastPresetStore {
    private var snapshot: BoardContrastPresetSnapshot

    public init(initialSnapshot: BoardContrastPresetSnapshot = BoardContrastPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardContrastPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardContrastPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardContrastPresetSnapshot()
    }
}

public final class UserDefaultsBoardContrastPresetStore: BoardContrastPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_contrast_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardContrastPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardContrastPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardContrastPresetSnapshot.self, from: data)
        } catch {
            throw BoardContrastPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardContrastPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardContrastPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardContrastPresetController {
    private let store: BoardContrastPresetStore
    public private(set) var snapshot: BoardContrastPresetSnapshot
    public private(set) var lastError: BoardContrastPresetError?

    public init(store: BoardContrastPresetStore = InMemoryBoardContrastPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardContrastPresetError {
            self.snapshot = BoardContrastPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardContrastPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLevel(_ level: BoardContrastLevel) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.level != level else {
            return false
        }
        return persist(BoardContrastPresetSnapshot(
            level: level,
            boldTileLabels: snapshot.boldTileLabels,
            outlineEmptyCells: snapshot.outlineEmptyCells
        ))
    }

    @discardableResult
    public func setBoldTileLabels(_ bold: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.boldTileLabels != bold else {
            return false
        }
        return persist(BoardContrastPresetSnapshot(
            level: snapshot.level,
            boldTileLabels: bold,
            outlineEmptyCells: snapshot.outlineEmptyCells
        ))
    }

    @discardableResult
    public func setOutlineEmptyCells(_ outline: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.outlineEmptyCells != outline else {
            return false
        }
        return persist(BoardContrastPresetSnapshot(
            level: snapshot.level,
            boldTileLabels: snapshot.boldTileLabels,
            outlineEmptyCells: outline
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardContrastPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardContrastPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardContrastPresetError {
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

public enum BoardContrastPresetVisualState: String, Equatable, Sendable {
    case standard
    case high
    case ultra
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardContrastPresetCardView: View {
    public let snapshot: BoardContrastPresetSnapshot
    public let onSelectLevel: ((BoardContrastLevel) -> Void)?
    public let onToggleBoldLabels: (() -> Void)?
    public let onToggleOutlineEmptyCells: (() -> Void)?

    public init(
        snapshot: BoardContrastPresetSnapshot,
        onSelectLevel: ((BoardContrastLevel) -> Void)? = nil,
        onToggleBoldLabels: (() -> Void)? = nil,
        onToggleOutlineEmptyCells: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLevel = onSelectLevel
        self.onToggleBoldLabels = onToggleBoldLabels
        self.onToggleOutlineEmptyCells = onToggleOutlineEmptyCells
    }

    public var visualState: BoardContrastPresetVisualState {
        switch snapshot.level {
        case .standard:
            return .standard
        case .high:
            return .high
        case .ultra:
            return .ultra
        }
    }

    public var accessibilitySummary: String {
        var parts = ["\(snapshot.level.displayName) board contrast."]
        if snapshot.boldTileLabels {
            parts.append("Bold tile labels enabled.")
        }
        if snapshot.outlineEmptyCells {
            parts.append("Empty cell outlines enabled.")
        }
        return parts.joined(separator: " ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.level == .standard ? "circle.lefthalf.fill" : "circle.righthalf.fill")
                    .foregroundColor(snapshot.level == .standard ? .secondary : .primary)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
            }
            if let onSelectLevel {
                HStack(spacing: 6) {
                    ForEach(BoardContrastLevel.allCases, id: \.self) { level in
                        Button(level.displayName) {
                            onSelectLevel(level)
                        }
                        .font(.caption2.weight(snapshot.level == level ? .bold : .regular))
                    }
                }
            }
            if onToggleBoldLabels != nil || onToggleOutlineEmptyCells != nil {
                HStack(spacing: 8) {
                    if let onToggleBoldLabels {
                        Button(snapshot.boldTileLabels ? "Bold: On" : "Bold: Off", action: onToggleBoldLabels)
                            .font(.caption2)
                    }
                    if let onToggleOutlineEmptyCells {
                        Button(snapshot.outlineEmptyCells ? "Outlines: On" : "Outlines: Off", action: onToggleOutlineEmptyCells)
                            .font(.caption2)
                    }
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardContrastPresetErrorBannerView: View {
    public let error: BoardContrastPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardContrastPresetError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(error.userFacingMessage))
    }
}
#endif
