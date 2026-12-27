import Foundation

public enum PlaytimeDayCalendar {
    public static func dayKey(for date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 1970
        let month = components.month ?? 1
        let day = components.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }
}

public struct PlaytimeSessionSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1
    public static let defaultDailyLimitSeconds = 1800

    public let schemaVersion: Int
    public private(set) var dayKey: String
    public private(set) var todaySeconds: Int
    public private(set) var lifetimeSeconds: Int
    public private(set) var sessionCount: Int
    public let dailyLimitSeconds: Int

    public init(
        schemaVersion: Int = PlaytimeSessionSnapshot.currentSchemaVersion,
        dayKey: String = PlaytimeDayCalendar.dayKey(for: Date()),
        todaySeconds: Int = 0,
        lifetimeSeconds: Int = 0,
        sessionCount: Int = 0,
        dailyLimitSeconds: Int = PlaytimeSessionSnapshot.defaultDailyLimitSeconds
    ) {
        self.schemaVersion = schemaVersion
        self.dayKey = dayKey
        self.todaySeconds = max(0, todaySeconds)
        self.lifetimeSeconds = max(0, lifetimeSeconds)
        self.sessionCount = max(0, sessionCount)
        self.dailyLimitSeconds = max(60, dailyLimitSeconds)
    }

    public var isDailyLimitReached: Bool {
        todaySeconds >= dailyLimitSeconds
    }

    public var remainingSecondsToday: Int {
        max(0, dailyLimitSeconds - todaySeconds)
    }

    public mutating func rolloverIfNeeded(for date: Date) {
        let currentDay = PlaytimeDayCalendar.dayKey(for: date)
        guard currentDay > dayKey else {
            return
        }
        dayKey = currentDay
        todaySeconds = 0
    }

    public mutating func recordDuration(seconds: Int, on date: Date = Date()) {
        rolloverIfNeeded(for: date)
        guard seconds > 0 else {
            return
        }
        todaySeconds += seconds
        lifetimeSeconds += seconds
        sessionCount += 1
    }
}

public enum PlaytimeSessionError: Error, Equatable, Sendable {
    case invalidDuration
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .invalidDuration:
            return "Session duration must be greater than zero seconds."
        case .unsupportedSchemaVersion(let version):
            return "Saved playtime data uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved playtime data could not be read."
        }
    }
}

public protocol PlaytimeSessionStore {
    func load() throws -> PlaytimeSessionSnapshot?
    func save(_ snapshot: PlaytimeSessionSnapshot) throws
    func clear()
}

public final class InMemoryPlaytimeSessionStore: PlaytimeSessionStore {
    private var stored: PlaytimeSessionSnapshot?

    public init(initialSnapshot: PlaytimeSessionSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> PlaytimeSessionSnapshot? {
        stored
    }

    public func save(_ snapshot: PlaytimeSessionSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsPlaytimeSessionStore: PlaytimeSessionStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.playtime_session.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> PlaytimeSessionSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: PlaytimeSessionSnapshot
        do {
            decoded = try decoder.decode(PlaytimeSessionSnapshot.self, from: data)
        } catch {
            throw PlaytimeSessionError.corruptedData
        }
        guard decoded.schemaVersion == PlaytimeSessionSnapshot.currentSchemaVersion else {
            throw PlaytimeSessionError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: PlaytimeSessionSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class PlaytimeSessionController {
    private let store: PlaytimeSessionStore
    private let dailyLimitSeconds: Int
    private var activeSessionStart: Date?
    public private(set) var snapshot: PlaytimeSessionSnapshot
    public private(set) var lastError: PlaytimeSessionError?

    public init(
        store: PlaytimeSessionStore = UserDefaultsPlaytimeSessionStore(),
        dailyLimitSeconds: Int = PlaytimeSessionSnapshot.defaultDailyLimitSeconds,
        referenceDate: Date = Date()
    ) {
        self.store = store
        self.dailyLimitSeconds = max(60, dailyLimitSeconds)
        do {
            if var loaded = try store.load() {
                loaded.rolloverIfNeeded(for: referenceDate)
                self.snapshot = loaded
            } else {
                self.snapshot = PlaytimeSessionSnapshot(
                    dayKey: PlaytimeDayCalendar.dayKey(for: referenceDate),
                    dailyLimitSeconds: self.dailyLimitSeconds
                )
            }
            self.lastError = nil
        } catch let error as PlaytimeSessionError {
            self.snapshot = PlaytimeSessionSnapshot(
                dayKey: PlaytimeDayCalendar.dayKey(for: referenceDate),
                dailyLimitSeconds: self.dailyLimitSeconds
            )
            self.lastError = error
        } catch {
            self.snapshot = PlaytimeSessionSnapshot(
                dayKey: PlaytimeDayCalendar.dayKey(for: referenceDate),
                dailyLimitSeconds: self.dailyLimitSeconds
            )
            self.lastError = .corruptedData
        }
    }

    public var isSessionActive: Bool {
        activeSessionStart != nil
    }

    public func startSession(at date: Date = Date()) {
        activeSessionStart = date
    }

    @discardableResult
    public func endSession(at date: Date = Date()) -> Int? {
        guard let start = activeSessionStart else {
            return nil
        }
        activeSessionStart = nil
        let elapsed = Int(date.timeIntervalSince(start))
        guard recordDuration(seconds: elapsed, on: date) else {
            return nil
        }
        return elapsed
    }

    @discardableResult
    public func recordDuration(seconds: Int, on date: Date = Date()) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard seconds > 0 else {
            lastError = .invalidDuration
            return false
        }
        var next = snapshot
        next.recordDuration(seconds: seconds, on: date)
        return persist(next)
    }

    public func clearError() {
        guard lastError != .corruptedData else {
            return
        }
        lastError = nil
    }

    public func reset(referenceDate: Date = Date()) {
        activeSessionStart = nil
        store.clear()
        snapshot = PlaytimeSessionSnapshot(
            dayKey: PlaytimeDayCalendar.dayKey(for: referenceDate),
            dailyLimitSeconds: dailyLimitSeconds
        )
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: PlaytimeSessionSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as PlaytimeSessionError {
            lastError = error
            return false
        } catch {
            lastError = .corruptedData
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct PlaytimeSummaryCardView: View {
    public enum VisualState: Equatable, Sendable {
        case normal
        case limitReached
    }

    public let snapshot: PlaytimeSessionSnapshot

    public init(snapshot: PlaytimeSessionSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: VisualState {
        snapshot.isDailyLimitReached ? .limitReached : .normal
    }

    public var todayMinutesText: String {
        "\(snapshot.todaySeconds / 60)m"
    }

    public var statusText: String {
        snapshot.isDailyLimitReached ? "Break time" : "\(snapshot.remainingSecondsToday / 60)m left"
    }

    public var accessibilitySummary: String {
        "Playtime today \(todayMinutesText) across \(snapshot.sessionCount) sessions, \(statusText)"
    }

    public var accessibilityHint: String {
        snapshot.isDailyLimitReached
            ? "Daily playtime limit reached. Consider taking a break"
            : "Tracks your daily play session duration"
    }

    public var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Playtime · \(snapshot.dayKey)")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.primary)
                Text("Today \(todayMinutesText) · \(snapshot.sessionCount) sessions")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text(statusText)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background((visualState == .limitReached ? Color.orange : Color.blue).opacity(0.16))
                .foregroundColor(visualState == .limitReached ? .orange : .blue)
                .clipShape(Capsule())
        }
        .padding(12)
        .background(visualState == .limitReached ? Color.orange.opacity(0.10) : Color.secondary.opacity(0.08))
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PlaytimeErrorBannerView: View {
    public let error: PlaytimeSessionError
    public let onReset: (() -> Void)?

    public init(error: PlaytimeSessionError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Playtime tracker error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore playtime tracking"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.orange)
                .padding(6)
                .background(Color.orange.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(error.userFacingMessage)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
            Spacer(minLength: 4)
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.orange.opacity(0.18))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
                    .accessibilityLabel("Reset playtime tracker")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        )
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
