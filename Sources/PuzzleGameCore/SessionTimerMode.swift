import Foundation

public enum SessionTimerStyle: String, Codable, Equatable, Sendable, CaseIterable {
    case hidden
    case elapsed
    case countdown

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .elapsed:
            return "Elapsed"
        case .countdown:
            return "Countdown"
        }
    }
}

public struct SessionTimerModeSnapshot: Codable, Equatable, Sendable {
    public static let supportedCountdownMinutes: [Int] = [3, 5, 10, 15]

    public let style: SessionTimerStyle
    public let countdownMinutes: Int
    public let showSeconds: Bool

    public init(
        style: SessionTimerStyle = .elapsed,
        countdownMinutes: Int = 5,
        showSeconds: Bool = true
    ) {
        self.style = style
        self.countdownMinutes = Self.supportedCountdownMinutes.contains(countdownMinutes) ? countdownMinutes : 5
        self.showSeconds = showSeconds
    }

    public var statusLabel: String {
        switch style {
        case .hidden:
            return "Timer hidden"
        case .elapsed:
            return showSeconds ? "Elapsed (mm:ss)" : "Elapsed (min)"
        case .countdown:
            return "Countdown \(countdownMinutes)m"
        }
    }
}

public enum SessionTimerModeError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Session timer mode data could not be loaded."
        case .saveFailed:
            return "Session timer mode data could not be saved."
        }
    }
}

public protocol SessionTimerModeStore {
    func load() throws -> SessionTimerModeSnapshot
    func save(_ snapshot: SessionTimerModeSnapshot) throws
    func clear()
}

public final class InMemorySessionTimerModeStore: SessionTimerModeStore {
    private var snapshot: SessionTimerModeSnapshot

    public init(initialSnapshot: SessionTimerModeSnapshot = SessionTimerModeSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> SessionTimerModeSnapshot {
        snapshot
    }

    public func save(_ snapshot: SessionTimerModeSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = SessionTimerModeSnapshot()
    }
}

public final class UserDefaultsSessionTimerModeStore: SessionTimerModeStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let style: SessionTimerStyle
        let countdownMinutes: Int
        let showSeconds: Bool
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.session_timer_mode.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SessionTimerModeSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return SessionTimerModeSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard SessionTimerModeSnapshot.supportedCountdownMinutes.contains(raw.countdownMinutes) else {
                throw SessionTimerModeError.corruptedData
            }
            return SessionTimerModeSnapshot(
                style: raw.style,
                countdownMinutes: raw.countdownMinutes,
                showSeconds: raw.showSeconds
            )
        } catch let error as SessionTimerModeError {
            throw error
        } catch {
            throw SessionTimerModeError.corruptedData
        }
    }

    public func save(_ snapshot: SessionTimerModeSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SessionTimerModeError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SessionTimerModeController {
    private let store: SessionTimerModeStore
    public private(set) var snapshot: SessionTimerModeSnapshot
    public private(set) var lastError: SessionTimerModeError?

    public init(store: SessionTimerModeStore = InMemorySessionTimerModeStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as SessionTimerModeError {
            self.snapshot = SessionTimerModeSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SessionTimerModeSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: SessionTimerStyle) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(SessionTimerModeSnapshot(
            style: style,
            countdownMinutes: snapshot.countdownMinutes,
            showSeconds: snapshot.showSeconds
        ))
    }

    @discardableResult
    public func setCountdownMinutes(_ minutes: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard SessionTimerModeSnapshot.supportedCountdownMinutes.contains(minutes),
              snapshot.countdownMinutes != minutes else {
            return false
        }
        return persist(SessionTimerModeSnapshot(
            style: snapshot.style,
            countdownMinutes: minutes,
            showSeconds: snapshot.showSeconds
        ))
    }

    @discardableResult
    public func setShowSeconds(_ showSeconds: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.showSeconds != showSeconds else {
            return false
        }
        return persist(SessionTimerModeSnapshot(
            style: snapshot.style,
            countdownMinutes: snapshot.countdownMinutes,
            showSeconds: showSeconds
        ))
    }

    public func reset() {
        store.clear()
        snapshot = SessionTimerModeSnapshot()
        lastError = nil
    }

    private func persist(_ updated: SessionTimerModeSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as SessionTimerModeError {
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

public enum SessionTimerModeVisualState: String, Equatable, Sendable {
    case hidden
    case elapsed
    case countdown
}

@available(macOS 11.0, iOS 14.0, *)
public struct SessionTimerModeCardView: View {
    public let snapshot: SessionTimerModeSnapshot
    public let onSelectStyle: ((SessionTimerStyle) -> Void)?
    public let onSelectCountdownMinutes: ((Int) -> Void)?
    public let onToggleShowSeconds: (() -> Void)?

    public init(
        snapshot: SessionTimerModeSnapshot,
        onSelectStyle: ((SessionTimerStyle) -> Void)? = nil,
        onSelectCountdownMinutes: ((Int) -> Void)? = nil,
        onToggleShowSeconds: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onSelectCountdownMinutes = onSelectCountdownMinutes
        self.onToggleShowSeconds = onToggleShowSeconds
    }

    public var visualState: SessionTimerModeVisualState {
        switch snapshot.style {
        case .hidden:
            return .hidden
        case .elapsed:
            return .elapsed
        case .countdown:
            return .countdown
        }
    }

    public var accessibilitySummary: String {
        switch snapshot.style {
        case .hidden:
            return "Session timer is hidden."
        case .elapsed:
            return snapshot.showSeconds ? "Elapsed session timer showing seconds." : "Elapsed session timer showing minutes."
        case .countdown:
            return "Countdown timer set to \(snapshot.countdownMinutes) minutes."
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.style == .hidden ? "timer.circle" : "timer")
                    .foregroundColor(snapshot.style == .hidden ? .secondary : .accentColor)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if snapshot.style == .elapsed, let onToggleShowSeconds {
                    Button(snapshot.showSeconds ? "Hide sec" : "Show sec", action: onToggleShowSeconds)
                        .font(.caption2.weight(.semibold))
                }
            }
            if let onSelectStyle {
                HStack(spacing: 6) {
                    ForEach(SessionTimerStyle.allCases, id: \.self) { style in
                        Button(style.displayName) {
                            onSelectStyle(style)
                        }
                        .font(.caption2.weight(snapshot.style == style ? .bold : .regular))
                    }
                }
            }
            if snapshot.style == .countdown, let onSelectCountdownMinutes {
                HStack(spacing: 6) {
                    ForEach(SessionTimerModeSnapshot.supportedCountdownMinutes, id: \.self) { minutes in
                        Button("\(minutes)m") {
                            onSelectCountdownMinutes(minutes)
                        }
                        .font(.caption2.monospacedDigit().weight(snapshot.countdownMinutes == minutes ? .bold : .regular))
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
public struct SessionTimerModeErrorBannerView: View {
    public let error: SessionTimerModeError
    public let onReset: (() -> Void)?

    public init(error: SessionTimerModeError, onReset: (() -> Void)? = nil) {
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
