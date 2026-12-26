import Foundation

public enum GameOverSummaryStyleOption: String, Codable, Equatable, Sendable, CaseIterable {
    case minimal
    case detailed
    case card
    case shareReady

    public var displayName: String {
        switch self {
        case .minimal:
            return "Minimal"
        case .detailed:
            return "Detailed"
        case .card:
            return "Card"
        case .shareReady:
            return "Share Ready"
        }
    }

    public var baseMetricCount: Int {
        switch self {
        case .minimal:
            return 2
        case .detailed:
            return 6
        case .card:
            return 4
        case .shareReady:
            return 5
        }
    }
}

public struct GameOverSummaryStylePresetSnapshot: Codable, Equatable, Sendable {
    public let style: GameOverSummaryStyleOption
    public let boostHighContrast: Bool
    public let includeShareBadge: Bool

    public init(
        style: GameOverSummaryStyleOption = .card,
        boostHighContrast: Bool = true,
        includeShareBadge: Bool = false
    ) {
        self.style = style
        self.boostHighContrast = boostHighContrast
        self.includeShareBadge = includeShareBadge
    }

    public var showsShareBadge: Bool {
        includeShareBadge && style != .minimal
    }

    public func effectiveMetricCount(isHighContrast: Bool = false) -> Int {
        let base = style.baseMetricCount
        if boostHighContrast && isHighContrast && style == .detailed {
            return max(base - 2, 2)
        }
        return base
    }

    public var statusLabel: String {
        var flags: [String] = []
        if boostHighContrast {
            flags.append("high-contrast")
        }
        if showsShareBadge {
            flags.append("share-badge")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum GameOverSummaryStylePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Game over summary style settings could not be loaded."
        case .saveFailed:
            return "Game over summary style settings could not be saved."
        }
    }
}

public protocol GameOverSummaryStylePresetStore {
    func load() throws -> GameOverSummaryStylePresetSnapshot
    func save(_ snapshot: GameOverSummaryStylePresetSnapshot) throws
    func clear()
}

public final class InMemoryGameOverSummaryStylePresetStore: GameOverSummaryStylePresetStore {
    private var snapshot: GameOverSummaryStylePresetSnapshot

    public init(initialSnapshot: GameOverSummaryStylePresetSnapshot = GameOverSummaryStylePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> GameOverSummaryStylePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: GameOverSummaryStylePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = GameOverSummaryStylePresetSnapshot()
    }
}

public final class UserDefaultsGameOverSummaryStylePresetStore: GameOverSummaryStylePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.game_over_summary_style_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> GameOverSummaryStylePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return GameOverSummaryStylePresetSnapshot()
        }
        do {
            return try decoder.decode(GameOverSummaryStylePresetSnapshot.self, from: data)
        } catch {
            throw GameOverSummaryStylePresetError.corruptedData
        }
    }

    public func save(_ snapshot: GameOverSummaryStylePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw GameOverSummaryStylePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class GameOverSummaryStylePresetController {
    private let store: GameOverSummaryStylePresetStore
    public private(set) var snapshot: GameOverSummaryStylePresetSnapshot
    public private(set) var lastError: GameOverSummaryStylePresetError?

    public init(store: GameOverSummaryStylePresetStore = InMemoryGameOverSummaryStylePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as GameOverSummaryStylePresetError {
            self.snapshot = GameOverSummaryStylePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = GameOverSummaryStylePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: GameOverSummaryStyleOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(GameOverSummaryStylePresetSnapshot(
            style: style,
            boostHighContrast: snapshot.boostHighContrast,
            includeShareBadge: snapshot.includeShareBadge
        ))
    }

    @discardableResult
    public func setBoostHighContrast(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.boostHighContrast != enabled else {
            return false
        }
        return persist(GameOverSummaryStylePresetSnapshot(
            style: snapshot.style,
            boostHighContrast: enabled,
            includeShareBadge: snapshot.includeShareBadge
        ))
    }

    @discardableResult
    public func setIncludeShareBadge(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != .minimal else {
            return false
        }
        guard snapshot.includeShareBadge != enabled else {
            return false
        }
        return persist(GameOverSummaryStylePresetSnapshot(
            style: snapshot.style,
            boostHighContrast: snapshot.boostHighContrast,
            includeShareBadge: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = GameOverSummaryStylePresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: GameOverSummaryStylePresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as GameOverSummaryStylePresetError {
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
public enum GameOverSummaryStylePresetVisualState: Equatable, Sendable {
    case compact
    case balanced
    case expressive
}

@available(macOS 11.0, iOS 14.0, *)
public struct GameOverSummaryStylePresetCardView: View {
    public let snapshot: GameOverSummaryStylePresetSnapshot
    public let onSelectStyle: ((GameOverSummaryStyleOption) -> Void)?
    public let onToggleBoostHighContrast: (() -> Void)?
    public let onToggleIncludeShareBadge: (() -> Void)?

    public init(
        snapshot: GameOverSummaryStylePresetSnapshot,
        onSelectStyle: ((GameOverSummaryStyleOption) -> Void)? = nil,
        onToggleBoostHighContrast: (() -> Void)? = nil,
        onToggleIncludeShareBadge: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleBoostHighContrast = onToggleBoostHighContrast
        self.onToggleIncludeShareBadge = onToggleIncludeShareBadge
    }

    public var visualState: GameOverSummaryStylePresetVisualState {
        switch snapshot.style {
        case .minimal:
            return .compact
        case .card:
            return .balanced
        case .detailed, .shareReady:
            return .expressive
        }
    }

    public var shareBadgeButtonLabel: String {
        if snapshot.showsShareBadge {
            return "Share Badge: On"
        }
        if snapshot.includeShareBadge {
            return "Share Badge: Hidden"
        }
        return "Share Badge: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Game over summary style: \(snapshot.statusLabel)"]
        if snapshot.boostHighContrast {
            parts.append("High contrast enabled")
        }
        if snapshot.showsShareBadge {
            parts.append("Share badge included")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Game Over Summary")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(GameOverSummaryStyleOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleBoostHighContrast?() }) {
                    Text(snapshot.boostHighContrast ? "High Contrast: On" : "High Contrast: Off")
                        .font(.caption)
                }
                Button(action: { onToggleIncludeShareBadge?() }) {
                    Text(shareBadgeButtonLabel)
                        .font(.caption)
                }
                .disabled(snapshot.style == .minimal)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct GameOverSummaryStylePresetErrorBannerView: View {
    public let error: GameOverSummaryStylePresetError
    public let onReset: (() -> Void)?

    public init(error: GameOverSummaryStylePresetError, onReset: (() -> Void)? = nil) {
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
