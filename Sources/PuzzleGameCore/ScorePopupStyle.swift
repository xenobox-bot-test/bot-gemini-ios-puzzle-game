import Foundation

public enum ScorePopupStyleOption: String, Codable, Equatable, Sendable, CaseIterable {
    case hidden
    case minimal
    case classic
    case bold

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .minimal:
            return "Minimal"
        case .classic:
            return "Classic"
        case .bold:
            return "Bold"
        }
    }

    public var scaleFactor: Double {
        switch self {
        case .hidden:
            return 0
        case .minimal:
            return 0.85
        case .classic:
            return 1.0
        case .bold:
            return 1.25
        }
    }
}

public struct ScorePopupStyleSnapshot: Codable, Equatable, Sendable {
    public static let defaultMinimumPoints: Int = 4
    public static let supportedMinimumPoints: [Int] = [4, 8, 16, 32, 64]

    public let style: ScorePopupStyleOption
    public let minimumPointsToShow: Int
    public let showPlusSign: Bool

    public init(
        style: ScorePopupStyleOption = .classic,
        minimumPointsToShow: Int = Self.defaultMinimumPoints,
        showPlusSign: Bool = true
    ) {
        self.style = style
        self.minimumPointsToShow = Self.supportedMinimumPoints.contains(minimumPointsToShow)
            ? minimumPointsToShow
            : Self.defaultMinimumPoints
        self.showPlusSign = showPlusSign
    }

    public func shouldDisplayPopup(for points: Int) -> Bool {
        style != .hidden && points >= minimumPointsToShow
    }

    public var statusLabel: String {
        if style == .hidden {
            return "Score popups hidden"
        }
        return "\(style.displayName) (\(minimumPointsToShow)+ pts)"
    }
}

public enum ScorePopupStyleError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Score popup style data could not be loaded."
        case .saveFailed:
            return "Score popup style data could not be saved."
        }
    }
}

public protocol ScorePopupStyleStore {
    func load() throws -> ScorePopupStyleSnapshot
    func save(_ snapshot: ScorePopupStyleSnapshot) throws
    func clear()
}

public final class InMemoryScorePopupStyleStore: ScorePopupStyleStore {
    private var snapshot: ScorePopupStyleSnapshot

    public init(initialSnapshot: ScorePopupStyleSnapshot = ScorePopupStyleSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> ScorePopupStyleSnapshot {
        snapshot
    }

    public func save(_ snapshot: ScorePopupStyleSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = ScorePopupStyleSnapshot()
    }
}

public final class UserDefaultsScorePopupStyleStore: ScorePopupStyleStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let style: ScorePopupStyleOption
        let minimumPointsToShow: Int
        let showPlusSign: Bool
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.score_popup_style.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> ScorePopupStyleSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return ScorePopupStyleSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard ScorePopupStyleSnapshot.supportedMinimumPoints.contains(raw.minimumPointsToShow) else {
                throw ScorePopupStyleError.corruptedData
            }
            return ScorePopupStyleSnapshot(
                style: raw.style,
                minimumPointsToShow: raw.minimumPointsToShow,
                showPlusSign: raw.showPlusSign
            )
        } catch let error as ScorePopupStyleError {
            throw error
        } catch {
            throw ScorePopupStyleError.corruptedData
        }
    }

    public func save(_ snapshot: ScorePopupStyleSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw ScorePopupStyleError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class ScorePopupStyleController {
    private let store: ScorePopupStyleStore
    public private(set) var snapshot: ScorePopupStyleSnapshot
    public private(set) var lastError: ScorePopupStyleError?

    public init(store: ScorePopupStyleStore = InMemoryScorePopupStyleStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as ScorePopupStyleError {
            self.snapshot = ScorePopupStyleSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = ScorePopupStyleSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: ScorePopupStyleOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(ScorePopupStyleSnapshot(
            style: style,
            minimumPointsToShow: snapshot.minimumPointsToShow,
            showPlusSign: snapshot.showPlusSign
        ))
    }

    @discardableResult
    public func setMinimumPointsToShow(_ points: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard ScorePopupStyleSnapshot.supportedMinimumPoints.contains(points),
              snapshot.minimumPointsToShow != points else {
            return false
        }
        return persist(ScorePopupStyleSnapshot(
            style: snapshot.style,
            minimumPointsToShow: points,
            showPlusSign: snapshot.showPlusSign
        ))
    }

    @discardableResult
    public func setShowPlusSign(_ show: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.showPlusSign != show else {
            return false
        }
        return persist(ScorePopupStyleSnapshot(
            style: snapshot.style,
            minimumPointsToShow: snapshot.minimumPointsToShow,
            showPlusSign: show
        ))
    }

    public func reset() {
        store.clear()
        snapshot = ScorePopupStyleSnapshot()
        lastError = nil
    }

    private func persist(_ updated: ScorePopupStyleSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as ScorePopupStyleError {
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

public enum ScorePopupStyleVisualState: String, Equatable, Sendable {
    case hidden
    case visible
}

@available(macOS 11.0, iOS 14.0, *)
public struct ScorePopupStyleCardView: View {
    public let snapshot: ScorePopupStyleSnapshot
    public let onSelectStyle: ((ScorePopupStyleOption) -> Void)?
    public let onSelectMinimumPoints: ((Int) -> Void)?
    public let onTogglePlusSign: (() -> Void)?

    public init(
        snapshot: ScorePopupStyleSnapshot,
        onSelectStyle: ((ScorePopupStyleOption) -> Void)? = nil,
        onSelectMinimumPoints: ((Int) -> Void)? = nil,
        onTogglePlusSign: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onSelectMinimumPoints = onSelectMinimumPoints
        self.onTogglePlusSign = onTogglePlusSign
    }

    public var visualState: ScorePopupStyleVisualState {
        snapshot.style == .hidden ? .hidden : .visible
    }

    public var accessibilitySummary: String {
        if snapshot.style == .hidden {
            return "Score popups are hidden."
        }
        let signNote = snapshot.showPlusSign ? "with plus sign" : "without plus sign"
        return "\(snapshot.style.displayName) score popups from \(snapshot.minimumPointsToShow) points, \(signNote)."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.style == .hidden ? "text.bubble" : "plus.bubble.fill")
                    .foregroundColor(snapshot.style == .hidden ? .secondary : .accentColor)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if snapshot.style != .hidden, let onTogglePlusSign {
                    Button(snapshot.showPlusSign ? "+ Sign" : "No +", action: onTogglePlusSign)
                        .font(.caption2.weight(.semibold))
                }
            }
            if let onSelectStyle {
                HStack(spacing: 6) {
                    ForEach(ScorePopupStyleOption.allCases, id: \.self) { option in
                        Button(option.displayName) {
                            onSelectStyle(option)
                        }
                        .font(.caption2.weight(snapshot.style == option ? .bold : .regular))
                    }
                }
            }
            if snapshot.style != .hidden, let onSelectMinimumPoints {
                HStack(spacing: 6) {
                    ForEach(ScorePopupStyleSnapshot.supportedMinimumPoints, id: \.self) { points in
                        Button("\(points)+") {
                            onSelectMinimumPoints(points)
                        }
                        .font(.caption2.monospacedDigit().weight(snapshot.minimumPointsToShow == points ? .bold : .regular))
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
public struct ScorePopupStyleErrorBannerView: View {
    public let error: ScorePopupStyleError
    public let onReset: (() -> Void)?

    public init(error: ScorePopupStyleError, onReset: (() -> Void)? = nil) {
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
