import Foundation

public enum BoardFrameThicknessOption: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case hairline
    case regular
    case chunky

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .hairline:
            return "Hairline"
        case .regular:
            return "Regular"
        case .chunky:
            return "Chunky"
        }
    }

    public var strokePoints: Double {
        switch self {
        case .none:
            return 0.0
        case .hairline:
            return 1.0
        case .regular:
            return 2.5
        case .chunky:
            return 4.5
        }
    }
}

public struct BoardFrameThicknessPresetSnapshot: Codable, Equatable, Sendable {
    public let thickness: BoardFrameThicknessOption
    public let adaptForCompactWidth: Bool
    public let highContrastStroke: Bool

    public init(
        thickness: BoardFrameThicknessOption = .regular,
        adaptForCompactWidth: Bool = true,
        highContrastStroke: Bool = false
    ) {
        self.thickness = thickness
        self.adaptForCompactWidth = adaptForCompactWidth
        self.highContrastStroke = highContrastStroke
    }

    public var isVisible: Bool {
        thickness != .none
    }

    public func effectiveStrokePoints(isCompactWidth: Bool = false) -> Double {
        guard isVisible else {
            return 0.0
        }
        if adaptForCompactWidth && isCompactWidth {
            return max(0.5, thickness.strokePoints * 0.6)
        }
        return thickness.strokePoints
    }

    public var statusLabel: String {
        guard isVisible else {
            return "None"
        }
        var suffixes: [String] = []
        if adaptForCompactWidth {
            suffixes.append("compact-fit")
        }
        if highContrastStroke {
            suffixes.append("high-contrast")
        }
        if suffixes.isEmpty {
            return thickness.displayName
        }
        return "\(thickness.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardFrameThicknessPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board frame thickness preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board frame thickness preset changes. Please try again."
        }
    }
}

public protocol BoardFrameThicknessPresetStore {
    func load() throws -> BoardFrameThicknessPresetSnapshot
    func save(_ snapshot: BoardFrameThicknessPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardFrameThicknessPresetStore: BoardFrameThicknessPresetStore {
    private var snapshot: BoardFrameThicknessPresetSnapshot

    public init(initialSnapshot: BoardFrameThicknessPresetSnapshot = BoardFrameThicknessPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardFrameThicknessPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardFrameThicknessPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardFrameThicknessPresetSnapshot()
    }
}

public final class UserDefaultsBoardFrameThicknessPresetStore: BoardFrameThicknessPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_frame_thickness_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardFrameThicknessPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardFrameThicknessPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardFrameThicknessPresetSnapshot.self, from: data)
        } catch {
            throw BoardFrameThicknessPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardFrameThicknessPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardFrameThicknessPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardFrameThicknessPresetController {
    private let store: BoardFrameThicknessPresetStore
    public private(set) var snapshot: BoardFrameThicknessPresetSnapshot
    public private(set) var lastError: BoardFrameThicknessPresetError?

    public init(store: BoardFrameThicknessPresetStore = InMemoryBoardFrameThicknessPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardFrameThicknessPresetError {
            self.snapshot = BoardFrameThicknessPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardFrameThicknessPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectThickness(_ thickness: BoardFrameThicknessOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.thickness != thickness else {
            return false
        }
        let next = BoardFrameThicknessPresetSnapshot(
            thickness: thickness,
            adaptForCompactWidth: snapshot.adaptForCompactWidth,
            highContrastStroke: snapshot.highContrastStroke
        )
        return persist(next)
    }

    @discardableResult
    public func setAdaptForCompactWidth(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.adaptForCompactWidth != enabled else {
            return false
        }
        let next = BoardFrameThicknessPresetSnapshot(
            thickness: snapshot.thickness,
            adaptForCompactWidth: enabled,
            highContrastStroke: snapshot.highContrastStroke
        )
        return persist(next)
    }

    @discardableResult
    public func setHighContrastStroke(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.highContrastStroke != enabled else {
            return false
        }
        let next = BoardFrameThicknessPresetSnapshot(
            thickness: snapshot.thickness,
            adaptForCompactWidth: snapshot.adaptForCompactWidth,
            highContrastStroke: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardFrameThicknessPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardFrameThicknessPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardFrameThicknessPresetError {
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

public enum BoardFrameThicknessPresetVisualState: Equatable, Sendable {
    case borderless
    case fine
    case bold
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardFrameThicknessPresetCardView: View {
    public let snapshot: BoardFrameThicknessPresetSnapshot
    public let onSelectThickness: ((BoardFrameThicknessOption) -> Void)?
    public let onToggleAdaptForCompactWidth: (() -> Void)?
    public let onToggleHighContrastStroke: (() -> Void)?

    public init(
        snapshot: BoardFrameThicknessPresetSnapshot,
        onSelectThickness: ((BoardFrameThicknessOption) -> Void)? = nil,
        onToggleAdaptForCompactWidth: (() -> Void)? = nil,
        onToggleHighContrastStroke: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectThickness = onSelectThickness
        self.onToggleAdaptForCompactWidth = onToggleAdaptForCompactWidth
        self.onToggleHighContrastStroke = onToggleHighContrastStroke
    }

    public var visualState: BoardFrameThicknessPresetVisualState {
        switch snapshot.thickness {
        case .none:
            return .borderless
        case .hairline:
            return .fine
        case .regular, .chunky:
            return .bold
        }
    }

    public var compactFitButtonLabel: String {
        guard snapshot.isVisible else {
            return "Compact Fit: Disabled"
        }
        return snapshot.adaptForCompactWidth ? "Compact Fit: On" : "Compact Fit: Off"
    }

    public var highContrastButtonLabel: String {
        guard snapshot.isVisible else {
            return "High Contrast: Disabled"
        }
        return snapshot.highContrastStroke ? "High Contrast: On" : "High Contrast: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board frame thickness: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.adaptForCompactWidth {
            parts.append("Adapted for compact width")
        }
        if snapshot.highContrastStroke {
            parts.append("High contrast stroke enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Frame Thickness")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardFrameThicknessOption.allCases, id: \.self) { thickness in
                    Button(action: { onSelectThickness?(thickness) }) {
                        Text(thickness.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleAdaptForCompactWidth?() }) {
                    Text(compactFitButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleHighContrastStroke?() }) {
                    Text(highContrastButtonLabel)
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
public struct BoardFrameThicknessPresetErrorBannerView: View {
    public let error: BoardFrameThicknessPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardFrameThicknessPresetError, onReset: (() -> Void)? = nil) {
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
