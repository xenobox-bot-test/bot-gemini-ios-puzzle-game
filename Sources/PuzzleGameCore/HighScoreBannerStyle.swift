import Foundation

public enum HighScoreBannerVariant: String, Codable, Equatable, Sendable, CaseIterable {
    case hidden
    case minimal
    case compact
    case celebration

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .minimal:
            return "Minimal"
        case .compact:
            return "Compact"
        case .celebration:
            return "Celebration"
        }
    }

    public var bannerHeightPoints: Double {
        switch self {
        case .hidden:
            return 0.0
        case .minimal:
            return 28.0
        case .compact:
            return 44.0
        case .celebration:
            return 72.0
        }
    }
}

public struct HighScoreBannerStyleSnapshot: Codable, Equatable, Sendable {
    public static let allowedAutoDismissSeconds: [Int] = [0, 3, 5, 8]
    public static let defaultAutoDismissSeconds: Int = 5

    public let variant: HighScoreBannerVariant
    public let showDeltaPoints: Bool
    public let autoDismissSeconds: Int

    public init(
        variant: HighScoreBannerVariant = .compact,
        showDeltaPoints: Bool = true,
        autoDismissSeconds: Int = defaultAutoDismissSeconds
    ) {
        self.variant = variant
        self.showDeltaPoints = showDeltaPoints
        if Self.allowedAutoDismissSeconds.contains(autoDismissSeconds) {
            self.autoDismissSeconds = autoDismissSeconds
        } else {
            self.autoDismissSeconds = Self.defaultAutoDismissSeconds
        }
    }

    public var isVisible: Bool {
        variant != .hidden
    }

    public var statusLabel: String {
        guard isVisible else {
            return "Hidden"
        }
        var details: [String] = []
        if showDeltaPoints {
            details.append("delta")
        }
        details.append(autoDismissSeconds == 0 ? "manual" : "\(autoDismissSeconds)s")
        return "\(variant.displayName) (\(details.joined(separator: ", ")))"
    }
}

public enum HighScoreBannerStyleError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "High score banner style settings could not be loaded."
        case .saveFailed:
            return "High score banner style settings could not be saved."
        }
    }
}

public protocol HighScoreBannerStyleStore {
    func load() throws -> HighScoreBannerStyleSnapshot
    func save(_ snapshot: HighScoreBannerStyleSnapshot) throws
    func clear()
}

public final class InMemoryHighScoreBannerStyleStore: HighScoreBannerStyleStore {
    private var snapshot: HighScoreBannerStyleSnapshot

    public init(initialSnapshot: HighScoreBannerStyleSnapshot = HighScoreBannerStyleSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> HighScoreBannerStyleSnapshot {
        snapshot
    }

    public func save(_ snapshot: HighScoreBannerStyleSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = HighScoreBannerStyleSnapshot()
    }
}

public final class UserDefaultsHighScoreBannerStyleStore: HighScoreBannerStyleStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.high_score_banner_style.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> HighScoreBannerStyleSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return HighScoreBannerStyleSnapshot()
        }
        let decoded: HighScoreBannerStyleSnapshot
        do {
            decoded = try decoder.decode(HighScoreBannerStyleSnapshot.self, from: data)
        } catch {
            throw HighScoreBannerStyleError.corruptedData
        }
        guard let rawObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawSeconds = rawObject["autoDismissSeconds"] as? Int,
              HighScoreBannerStyleSnapshot.allowedAutoDismissSeconds.contains(rawSeconds) else {
            throw HighScoreBannerStyleError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: HighScoreBannerStyleSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw HighScoreBannerStyleError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class HighScoreBannerStyleController {
    private let store: HighScoreBannerStyleStore
    public private(set) var snapshot: HighScoreBannerStyleSnapshot
    public private(set) var lastError: HighScoreBannerStyleError?

    public init(store: HighScoreBannerStyleStore = InMemoryHighScoreBannerStyleStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as HighScoreBannerStyleError {
            self.snapshot = HighScoreBannerStyleSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = HighScoreBannerStyleSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectVariant(_ variant: HighScoreBannerVariant) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.variant != variant else {
            return false
        }
        return persist(HighScoreBannerStyleSnapshot(
            variant: variant,
            showDeltaPoints: snapshot.showDeltaPoints,
            autoDismissSeconds: snapshot.autoDismissSeconds
        ))
    }

    @discardableResult
    public func setShowDeltaPoints(_ show: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.showDeltaPoints != show else {
            return false
        }
        return persist(HighScoreBannerStyleSnapshot(
            variant: snapshot.variant,
            showDeltaPoints: show,
            autoDismissSeconds: snapshot.autoDismissSeconds
        ))
    }

    @discardableResult
    public func selectAutoDismissSeconds(_ seconds: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard HighScoreBannerStyleSnapshot.allowedAutoDismissSeconds.contains(seconds) else {
            return false
        }
        guard snapshot.autoDismissSeconds != seconds else {
            return false
        }
        return persist(HighScoreBannerStyleSnapshot(
            variant: snapshot.variant,
            showDeltaPoints: snapshot.showDeltaPoints,
            autoDismissSeconds: seconds
        ))
    }

    public func reset() {
        store.clear()
        snapshot = HighScoreBannerStyleSnapshot()
        lastError = nil
    }

    private func persist(_ updated: HighScoreBannerStyleSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as HighScoreBannerStyleError {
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
public enum HighScoreBannerStyleVisualState: Equatable, Sendable {
    case hidden
    case standard
    case celebratory
}

@available(macOS 11.0, iOS 14.0, *)
public struct HighScoreBannerStyleCardView: View {
    public let snapshot: HighScoreBannerStyleSnapshot
    public let onSelectVariant: ((HighScoreBannerVariant) -> Void)?
    public let onToggleDeltaPoints: (() -> Void)?
    public let onSelectAutoDismissSeconds: ((Int) -> Void)?

    public init(
        snapshot: HighScoreBannerStyleSnapshot,
        onSelectVariant: ((HighScoreBannerVariant) -> Void)? = nil,
        onToggleDeltaPoints: (() -> Void)? = nil,
        onSelectAutoDismissSeconds: ((Int) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectVariant = onSelectVariant
        self.onToggleDeltaPoints = onToggleDeltaPoints
        self.onSelectAutoDismissSeconds = onSelectAutoDismissSeconds
    }

    public var visualState: HighScoreBannerStyleVisualState {
        guard snapshot.isVisible else {
            return .hidden
        }
        return snapshot.variant == .celebration ? .celebratory : .standard
    }

    public var accessibilitySummary: String {
        var parts = ["High score banner style: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.showDeltaPoints {
            parts.append("Delta points shown")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("High Score Banner")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(HighScoreBannerVariant.allCases, id: \.self) { variant in
                    Button(action: { onSelectVariant?(variant) }) {
                        Text(variant.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 6) {
                ForEach(HighScoreBannerStyleSnapshot.allowedAutoDismissSeconds, id: \.self) { seconds in
                    Button(action: { onSelectAutoDismissSeconds?(seconds) }) {
                        Text(seconds == 0 ? "Manual" : "\(seconds)s")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                    }
                }
            }

            Button(action: { onToggleDeltaPoints?() }) {
                Text(snapshot.showDeltaPoints ? "Delta Points: On" : "Delta Points: Off")
                    .font(.caption)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct HighScoreBannerStyleErrorBannerView: View {
    public let error: HighScoreBannerStyleError
    public let onReset: (() -> Void)?

    public init(error: HighScoreBannerStyleError, onReset: (() -> Void)? = nil) {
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
