import Foundation

public enum ScoreBadgeLayoutOption: String, Codable, Equatable, Sendable, CaseIterable {
    case compact
    case standard
    case stacked
    case wide

    public var displayName: String {
        switch self {
        case .compact:
            return "Compact"
        case .standard:
            return "Standard"
        case .stacked:
            return "Stacked"
        case .wide:
            return "Wide"
        }
    }

    public var columnCount: Int {
        switch self {
        case .compact, .standard, .wide:
            return 2
        case .stacked:
            return 1
        }
    }
}

public struct ScoreBadgeLayoutPresetSnapshot: Codable, Equatable, Sendable {
    public let layout: ScoreBadgeLayoutOption
    public let showBestDelta: Bool
    public let alignNumbersTrailing: Bool

    public init(
        layout: ScoreBadgeLayoutOption = .standard,
        showBestDelta: Bool = true,
        alignNumbersTrailing: Bool = false
    ) {
        self.layout = layout
        self.showBestDelta = showBestDelta
        self.alignNumbersTrailing = alignNumbersTrailing
    }

    public var showsDeltaInCurrentLayout: Bool {
        showBestDelta && layout != .compact
    }

    public var statusLabel: String {
        var flags: [String] = []
        if showsDeltaInCurrentLayout {
            flags.append("delta")
        }
        if alignNumbersTrailing {
            flags.append("trailing")
        }
        guard !flags.isEmpty else {
            return layout.displayName
        }
        return "\(layout.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum ScoreBadgeLayoutPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Score badge layout settings could not be loaded."
        case .saveFailed:
            return "Score badge layout settings could not be saved."
        }
    }
}

public protocol ScoreBadgeLayoutPresetStore {
    func load() throws -> ScoreBadgeLayoutPresetSnapshot
    func save(_ snapshot: ScoreBadgeLayoutPresetSnapshot) throws
    func clear()
}

public final class InMemoryScoreBadgeLayoutPresetStore: ScoreBadgeLayoutPresetStore {
    private var snapshot: ScoreBadgeLayoutPresetSnapshot

    public init(initialSnapshot: ScoreBadgeLayoutPresetSnapshot = ScoreBadgeLayoutPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> ScoreBadgeLayoutPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: ScoreBadgeLayoutPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = ScoreBadgeLayoutPresetSnapshot()
    }
}

public final class UserDefaultsScoreBadgeLayoutPresetStore: ScoreBadgeLayoutPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.score_badge_layout_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> ScoreBadgeLayoutPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return ScoreBadgeLayoutPresetSnapshot()
        }
        do {
            return try decoder.decode(ScoreBadgeLayoutPresetSnapshot.self, from: data)
        } catch {
            throw ScoreBadgeLayoutPresetError.corruptedData
        }
    }

    public func save(_ snapshot: ScoreBadgeLayoutPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw ScoreBadgeLayoutPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class ScoreBadgeLayoutPresetController {
    private let store: ScoreBadgeLayoutPresetStore
    public private(set) var snapshot: ScoreBadgeLayoutPresetSnapshot
    public private(set) var lastError: ScoreBadgeLayoutPresetError?

    public init(store: ScoreBadgeLayoutPresetStore = InMemoryScoreBadgeLayoutPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as ScoreBadgeLayoutPresetError {
            self.snapshot = ScoreBadgeLayoutPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = ScoreBadgeLayoutPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLayout(_ layout: ScoreBadgeLayoutOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.layout != layout else {
            return false
        }
        return persist(ScoreBadgeLayoutPresetSnapshot(
            layout: layout,
            showBestDelta: snapshot.showBestDelta,
            alignNumbersTrailing: snapshot.alignNumbersTrailing
        ))
    }

    @discardableResult
    public func setShowBestDelta(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.layout != .compact else {
            return false
        }
        guard snapshot.showBestDelta != enabled else {
            return false
        }
        return persist(ScoreBadgeLayoutPresetSnapshot(
            layout: snapshot.layout,
            showBestDelta: enabled,
            alignNumbersTrailing: snapshot.alignNumbersTrailing
        ))
    }

    @discardableResult
    public func setAlignNumbersTrailing(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.alignNumbersTrailing != enabled else {
            return false
        }
        return persist(ScoreBadgeLayoutPresetSnapshot(
            layout: snapshot.layout,
            showBestDelta: snapshot.showBestDelta,
            alignNumbersTrailing: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = ScoreBadgeLayoutPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: ScoreBadgeLayoutPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as ScoreBadgeLayoutPresetError {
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
public enum ScoreBadgeLayoutPresetVisualState: Equatable, Sendable {
    case condensed
    case balanced
    case spacious
}

@available(macOS 11.0, iOS 14.0, *)
public struct ScoreBadgeLayoutPresetCardView: View {
    public let snapshot: ScoreBadgeLayoutPresetSnapshot
    public let onSelectLayout: ((ScoreBadgeLayoutOption) -> Void)?
    public let onToggleShowBestDelta: (() -> Void)?
    public let onToggleAlignNumbersTrailing: (() -> Void)?

    public init(
        snapshot: ScoreBadgeLayoutPresetSnapshot,
        onSelectLayout: ((ScoreBadgeLayoutOption) -> Void)? = nil,
        onToggleShowBestDelta: (() -> Void)? = nil,
        onToggleAlignNumbersTrailing: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLayout = onSelectLayout
        self.onToggleShowBestDelta = onToggleShowBestDelta
        self.onToggleAlignNumbersTrailing = onToggleAlignNumbersTrailing
    }

    public var visualState: ScoreBadgeLayoutPresetVisualState {
        switch snapshot.layout {
        case .compact:
            return .condensed
        case .standard:
            return .balanced
        case .stacked, .wide:
            return .spacious
        }
    }

    public var bestDeltaButtonLabel: String {
        if snapshot.showsDeltaInCurrentLayout {
            return "Best Delta: On"
        }
        if snapshot.showBestDelta {
            return "Best Delta: Hidden"
        }
        return "Best Delta: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Score badge layout: \(snapshot.statusLabel)"]
        if snapshot.showsDeltaInCurrentLayout {
            parts.append("Best score delta shown")
        }
        if snapshot.alignNumbersTrailing {
            parts.append("Trailing number alignment enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Score Badge Layout")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(ScoreBadgeLayoutOption.allCases, id: \.self) { layout in
                    Button(action: { onSelectLayout?(layout) }) {
                        Text(layout.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleShowBestDelta?() }) {
                    Text(bestDeltaButtonLabel)
                        .font(.caption)
                }
                .disabled(snapshot.layout == .compact)
                Button(action: { onToggleAlignNumbersTrailing?() }) {
                    Text(snapshot.alignNumbersTrailing ? "Trailing: On" : "Trailing: Off")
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
public struct ScoreBadgeLayoutPresetErrorBannerView: View {
    public let error: ScoreBadgeLayoutPresetError
    public let onReset: (() -> Void)?

    public init(error: ScoreBadgeLayoutPresetError, onReset: (() -> Void)? = nil) {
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
