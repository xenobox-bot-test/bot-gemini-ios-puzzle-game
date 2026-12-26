import Foundation

public enum BoardPaddingOption: String, Codable, Equatable, Sendable, CaseIterable {
    case tight
    case standard
    case roomy
    case focus

    public var displayName: String {
        switch self {
        case .tight:
            return "Tight"
        case .standard:
            return "Standard"
        case .roomy:
            return "Roomy"
        case .focus:
            return "Focus"
        }
    }

    public var outerMarginPoints: Double {
        switch self {
        case .tight:
            return 8.0
        case .standard:
            return 16.0
        case .roomy:
            return 28.0
        case .focus:
            return 40.0
        }
    }
}

public struct BoardPaddingPresetSnapshot: Codable, Equatable, Sendable {
    public let option: BoardPaddingOption
    public let centerVertically: Bool
    public let compactInLandscape: Bool

    public init(
        option: BoardPaddingOption = .standard,
        centerVertically: Bool = true,
        compactInLandscape: Bool = true
    ) {
        self.option = option
        self.centerVertically = centerVertically
        self.compactInLandscape = compactInLandscape
    }

    public func effectiveMarginPoints(isLandscape: Bool = false) -> Double {
        if compactInLandscape && isLandscape {
            return max(4.0, option.outerMarginPoints * 0.5)
        }
        return option.outerMarginPoints
    }

    public var statusLabel: String {
        var flags: [String] = []
        if centerVertically {
            flags.append("centered")
        }
        if compactInLandscape {
            flags.append("compact land")
        }
        guard !flags.isEmpty else {
            return "\(option.displayName) (\(Int(option.outerMarginPoints))pt)"
        }
        return "\(option.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum BoardPaddingPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board padding preset data could not be loaded."
        case .saveFailed:
            return "Board padding preset data could not be saved."
        }
    }
}

public protocol BoardPaddingPresetStore {
    func load() throws -> BoardPaddingPresetSnapshot
    func save(_ snapshot: BoardPaddingPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardPaddingPresetStore: BoardPaddingPresetStore {
    private var snapshot: BoardPaddingPresetSnapshot

    public init(initialSnapshot: BoardPaddingPresetSnapshot = BoardPaddingPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardPaddingPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardPaddingPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardPaddingPresetSnapshot()
    }
}

public final class UserDefaultsBoardPaddingPresetStore: BoardPaddingPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_padding_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardPaddingPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardPaddingPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardPaddingPresetSnapshot.self, from: data)
        } catch {
            throw BoardPaddingPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardPaddingPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardPaddingPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardPaddingPresetController {
    private let store: BoardPaddingPresetStore
    public private(set) var snapshot: BoardPaddingPresetSnapshot
    public private(set) var lastError: BoardPaddingPresetError?

    public init(store: BoardPaddingPresetStore = InMemoryBoardPaddingPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardPaddingPresetError {
            self.snapshot = BoardPaddingPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardPaddingPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectOption(_ option: BoardPaddingOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.option != option else {
            return false
        }
        return persist(BoardPaddingPresetSnapshot(
            option: option,
            centerVertically: snapshot.centerVertically,
            compactInLandscape: snapshot.compactInLandscape
        ))
    }

    @discardableResult
    public func setCenterVertically(_ centered: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.centerVertically != centered else {
            return false
        }
        return persist(BoardPaddingPresetSnapshot(
            option: snapshot.option,
            centerVertically: centered,
            compactInLandscape: snapshot.compactInLandscape
        ))
    }

    @discardableResult
    public func setCompactInLandscape(_ compact: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.compactInLandscape != compact else {
            return false
        }
        return persist(BoardPaddingPresetSnapshot(
            option: snapshot.option,
            centerVertically: snapshot.centerVertically,
            compactInLandscape: compact
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardPaddingPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardPaddingPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardPaddingPresetError {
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
public enum BoardPaddingPresetVisualState: Equatable, Sendable {
    case compact
    case balanced
    case spacious
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardPaddingPresetCardView: View {
    public let snapshot: BoardPaddingPresetSnapshot
    public let onSelectOption: ((BoardPaddingOption) -> Void)?
    public let onToggleCenterVertically: (() -> Void)?
    public let onToggleCompactInLandscape: (() -> Void)?

    public init(
        snapshot: BoardPaddingPresetSnapshot,
        onSelectOption: ((BoardPaddingOption) -> Void)? = nil,
        onToggleCenterVertically: (() -> Void)? = nil,
        onToggleCompactInLandscape: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectOption = onSelectOption
        self.onToggleCenterVertically = onToggleCenterVertically
        self.onToggleCompactInLandscape = onToggleCompactInLandscape
    }

    public var visualState: BoardPaddingPresetVisualState {
        switch snapshot.option {
        case .tight:
            return .compact
        case .standard:
            return .balanced
        case .roomy, .focus:
            return .spacious
        }
    }

    public var accessibilitySummary: String {
        var parts = ["Board padding: \(snapshot.statusLabel)"]
        if snapshot.centerVertically {
            parts.append("Vertically centered")
        }
        if snapshot.compactInLandscape {
            parts.append("Compact landscape margins enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Padding")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardPaddingOption.allCases, id: \.self) { option in
                    Button(action: { onSelectOption?(option) }) {
                        Text(option.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleCenterVertically?() }) {
                    Text(snapshot.centerVertically ? "Center: On" : "Center: Off")
                        .font(.caption)
                }
                Button(action: { onToggleCompactInLandscape?() }) {
                    Text(snapshot.compactInLandscape ? "Compact Land: On" : "Compact Land: Off")
                        .font(.caption)
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardPaddingPresetErrorBannerView: View {
    public let error: BoardPaddingPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardPaddingPresetError, onReset: (() -> Void)? = nil) {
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
