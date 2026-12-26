import Foundation

public enum BoardBackdropBlurOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case soft
    case frosted
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .soft:
            return "Soft"
        case .frosted:
            return "Frosted"
        case .deep:
            return "Deep"
        }
    }

    public var blurRadiusPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .soft:
            return 4.0
        case .frosted:
            return 10.0
        case .deep:
            return 18.0
        }
    }
}

public struct BoardBackdropBlurPresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardBackdropBlurOption
    public let respectReduceTransparency: Bool
    public let tintWithThemeColor: Bool

    public init(
        style: BoardBackdropBlurOption = .soft,
        respectReduceTransparency: Bool = true,
        tintWithThemeColor: Bool = false
    ) {
        self.style = style
        self.respectReduceTransparency = respectReduceTransparency
        self.tintWithThemeColor = tintWithThemeColor
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveBlurRadius(reduceTransparencyEnabled: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if respectReduceTransparency && reduceTransparencyEnabled {
            return 0.0
        }
        return style.blurRadiusPoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var flags: [String] = []
        if respectReduceTransparency {
            flags.append("transparency-safe")
        }
        if tintWithThemeColor {
            flags.append("tinted")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum BoardBackdropBlurPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board backdrop blur settings could not be loaded."
        case .saveFailed:
            return "Board backdrop blur settings could not be saved."
        }
    }
}

public protocol BoardBackdropBlurPresetStore {
    func load() throws -> BoardBackdropBlurPresetSnapshot
    func save(_ snapshot: BoardBackdropBlurPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardBackdropBlurPresetStore: BoardBackdropBlurPresetStore {
    private var snapshot: BoardBackdropBlurPresetSnapshot

    public init(initialSnapshot: BoardBackdropBlurPresetSnapshot = BoardBackdropBlurPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardBackdropBlurPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardBackdropBlurPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardBackdropBlurPresetSnapshot()
    }
}

public final class UserDefaultsBoardBackdropBlurPresetStore: BoardBackdropBlurPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_backdrop_blur_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardBackdropBlurPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardBackdropBlurPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardBackdropBlurPresetSnapshot.self, from: data)
        } catch {
            throw BoardBackdropBlurPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardBackdropBlurPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardBackdropBlurPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardBackdropBlurPresetController {
    private let store: BoardBackdropBlurPresetStore
    public private(set) var snapshot: BoardBackdropBlurPresetSnapshot
    public private(set) var lastError: BoardBackdropBlurPresetError?

    public init(store: BoardBackdropBlurPresetStore = InMemoryBoardBackdropBlurPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardBackdropBlurPresetError {
            self.snapshot = BoardBackdropBlurPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardBackdropBlurPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardBackdropBlurOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(BoardBackdropBlurPresetSnapshot(
            style: style,
            respectReduceTransparency: snapshot.respectReduceTransparency,
            tintWithThemeColor: snapshot.tintWithThemeColor
        ))
    }

    @discardableResult
    public func setRespectReduceTransparency(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.respectReduceTransparency != enabled else {
            return false
        }
        return persist(BoardBackdropBlurPresetSnapshot(
            style: snapshot.style,
            respectReduceTransparency: enabled,
            tintWithThemeColor: snapshot.tintWithThemeColor
        ))
    }

    @discardableResult
    public func setTintWithThemeColor(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.tintWithThemeColor != enabled else {
            return false
        }
        return persist(BoardBackdropBlurPresetSnapshot(
            style: snapshot.style,
            respectReduceTransparency: snapshot.respectReduceTransparency,
            tintWithThemeColor: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardBackdropBlurPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardBackdropBlurPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardBackdropBlurPresetError {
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
public enum BoardBackdropBlurPresetVisualState: Equatable, Sendable {
    case clear
    case lightBlur
    case heavyBlur
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardBackdropBlurPresetCardView: View {
    public let snapshot: BoardBackdropBlurPresetSnapshot
    public let onSelectStyle: ((BoardBackdropBlurOption) -> Void)?
    public let onToggleRespectReduceTransparency: (() -> Void)?
    public let onToggleTintWithThemeColor: (() -> Void)?

    public init(
        snapshot: BoardBackdropBlurPresetSnapshot,
        onSelectStyle: ((BoardBackdropBlurOption) -> Void)? = nil,
        onToggleRespectReduceTransparency: (() -> Void)? = nil,
        onToggleTintWithThemeColor: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleRespectReduceTransparency = onToggleRespectReduceTransparency
        self.onToggleTintWithThemeColor = onToggleTintWithThemeColor
    }

    public var visualState: BoardBackdropBlurPresetVisualState {
        switch snapshot.style {
        case .off:
            return .clear
        case .soft:
            return .lightBlur
        case .frosted, .deep:
            return .heavyBlur
        }
    }

    public var accessibilitySummary: String {
        var parts = ["Board backdrop blur: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.respectReduceTransparency {
            parts.append("Reduce Transparency respected")
        }
        if snapshot.tintWithThemeColor {
            parts.append("Theme color tint enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var transparencySafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Transparency-Safe: Disabled"
        }
        return snapshot.respectReduceTransparency ? "Transparency-Safe: On" : "Transparency-Safe: Off"
    }

    public var themeTintButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Theme Tint: Disabled"
        }
        return snapshot.tintWithThemeColor ? "Theme Tint: On" : "Theme Tint: Off"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Backdrop Blur")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardBackdropBlurOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleRespectReduceTransparency?() }) {
                    Text(transparencySafeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleTintWithThemeColor?() }) {
                    Text(themeTintButtonLabel)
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
public struct BoardBackdropBlurPresetErrorBannerView: View {
    public let error: BoardBackdropBlurPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardBackdropBlurPresetError, onReset: (() -> Void)? = nil) {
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
