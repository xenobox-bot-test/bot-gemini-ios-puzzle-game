import Foundation

public enum BoardInnerBevelDepth: String, Codable, Equatable, Sendable, CaseIterable {
    case flat
    case whisper
    case medium
    case carved

    public var displayName: String {
        switch self {
        case .flat:
            return "Flat"
        case .whisper:
            return "Whisper"
        case .medium:
            return "Medium"
        case .carved:
            return "Carved"
        }
    }

    public var depthPoints: Double {
        switch self {
        case .flat:
            return 0.0
        case .whisper:
            return 1.0
        case .medium:
            return 2.25
        case .carved:
            return 3.75
        }
    }
}

public struct BoardInnerBevelPresetSnapshot: Codable, Equatable, Sendable {
    public let depth: BoardInnerBevelDepth
    public let softenInDarkMode: Bool
    public let matchBoardCornerRadius: Bool

    public init(
        depth: BoardInnerBevelDepth = .whisper,
        softenInDarkMode: Bool = true,
        matchBoardCornerRadius: Bool = true
    ) {
        self.depth = depth
        self.softenInDarkMode = softenInDarkMode
        self.matchBoardCornerRadius = matchBoardCornerRadius
    }

    public var isEnabled: Bool {
        depth != .flat
    }

    public func effectiveDepthPoints(isDarkMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if softenInDarkMode && isDarkMode {
            return max(0.5, depth.depthPoints * 0.6)
        }
        return depth.depthPoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Flat"
        }
        var suffixes: [String] = []
        if softenInDarkMode {
            suffixes.append("dark-soft")
        }
        if matchBoardCornerRadius {
            suffixes.append("corner-match")
        }
        if suffixes.isEmpty {
            return depth.displayName
        }
        return "\(depth.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardInnerBevelPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board inner bevel preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board inner bevel preset changes. Please try again."
        }
    }
}

public protocol BoardInnerBevelPresetStore {
    func load() throws -> BoardInnerBevelPresetSnapshot
    func save(_ snapshot: BoardInnerBevelPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardInnerBevelPresetStore: BoardInnerBevelPresetStore {
    private var snapshot: BoardInnerBevelPresetSnapshot

    public init(initialSnapshot: BoardInnerBevelPresetSnapshot = BoardInnerBevelPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardInnerBevelPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardInnerBevelPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardInnerBevelPresetSnapshot()
    }
}

public final class UserDefaultsBoardInnerBevelPresetStore: BoardInnerBevelPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_inner_bevel_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardInnerBevelPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardInnerBevelPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardInnerBevelPresetSnapshot.self, from: data)
        } catch {
            throw BoardInnerBevelPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardInnerBevelPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardInnerBevelPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardInnerBevelPresetController {
    private let store: BoardInnerBevelPresetStore
    public private(set) var snapshot: BoardInnerBevelPresetSnapshot
    public private(set) var lastError: BoardInnerBevelPresetError?

    public init(store: BoardInnerBevelPresetStore = InMemoryBoardInnerBevelPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardInnerBevelPresetError {
            self.snapshot = BoardInnerBevelPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardInnerBevelPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectDepth(_ depth: BoardInnerBevelDepth) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.depth != depth else {
            return false
        }
        let next = BoardInnerBevelPresetSnapshot(
            depth: depth,
            softenInDarkMode: snapshot.softenInDarkMode,
            matchBoardCornerRadius: snapshot.matchBoardCornerRadius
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
        let next = BoardInnerBevelPresetSnapshot(
            depth: snapshot.depth,
            softenInDarkMode: enabled,
            matchBoardCornerRadius: snapshot.matchBoardCornerRadius
        )
        return persist(next)
    }

    @discardableResult
    public func setMatchBoardCornerRadius(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.matchBoardCornerRadius != enabled else {
            return false
        }
        let next = BoardInnerBevelPresetSnapshot(
            depth: snapshot.depth,
            softenInDarkMode: snapshot.softenInDarkMode,
            matchBoardCornerRadius: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardInnerBevelPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardInnerBevelPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardInnerBevelPresetError {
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

public enum BoardInnerBevelPresetVisualState: Equatable, Sendable {
    case flat
    case subtle
    case sculpted
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardInnerBevelPresetCardView: View {
    public let snapshot: BoardInnerBevelPresetSnapshot
    public let onSelectDepth: ((BoardInnerBevelDepth) -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?
    public let onToggleMatchBoardCornerRadius: (() -> Void)?

    public init(
        snapshot: BoardInnerBevelPresetSnapshot,
        onSelectDepth: ((BoardInnerBevelDepth) -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil,
        onToggleMatchBoardCornerRadius: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectDepth = onSelectDepth
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
        self.onToggleMatchBoardCornerRadius = onToggleMatchBoardCornerRadius
    }

    public var visualState: BoardInnerBevelPresetVisualState {
        switch snapshot.depth {
        case .flat:
            return .flat
        case .whisper:
            return .subtle
        case .medium, .carved:
            return .sculpted
        }
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var cornerMatchButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Corner Match: Disabled"
        }
        return snapshot.matchBoardCornerRadius ? "Corner Match: On" : "Corner Match: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board inner bevel: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        if snapshot.matchBoardCornerRadius {
            parts.append("Matched to board corner radius")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Inner Bevel")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardInnerBevelDepth.allCases, id: \.self) { depth in
                    Button(action: { onSelectDepth?(depth) }) {
                        Text(depth.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleMatchBoardCornerRadius?() }) {
                    Text(cornerMatchButtonLabel)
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
public struct BoardInnerBevelPresetErrorBannerView: View {
    public let error: BoardInnerBevelPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardInnerBevelPresetError, onReset: (() -> Void)? = nil) {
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
