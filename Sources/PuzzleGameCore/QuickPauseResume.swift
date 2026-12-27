import Foundation

public enum GamePauseReason: String, CaseIterable, Equatable, Codable, Sendable {
    case userRequested
    case appBackgrounded
    case dailyLimitPrompt

    public var displayTitle: String {
        switch self {
        case .userRequested:
            return "Paused"
        case .appBackgrounded:
            return "Paused (Background)"
        case .dailyLimitPrompt:
            return "Break Suggested"
        }
    }
}

public struct QuickPauseResumeSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var isPaused: Bool
    public private(set) var reason: GamePauseReason?
    public private(set) var pausedAt: Date?
    public private(set) var totalPausedSeconds: Int
    public private(set) var pauseCount: Int

    public init(
        schemaVersion: Int = QuickPauseResumeSnapshot.currentSchemaVersion,
        isPaused: Bool = false,
        reason: GamePauseReason? = nil,
        pausedAt: Date? = nil,
        totalPausedSeconds: Int = 0,
        pauseCount: Int = 0
    ) {
        self.schemaVersion = schemaVersion
        self.isPaused = isPaused
        self.reason = isPaused ? reason : nil
        self.pausedAt = isPaused ? pausedAt : nil
        self.totalPausedSeconds = max(0, totalPausedSeconds)
        self.pauseCount = max(0, pauseCount)
    }

    public mutating func pause(reason: GamePauseReason, at date: Date = Date()) -> Bool {
        guard !isPaused else {
            return false
        }
        isPaused = true
        self.reason = reason
        pausedAt = date
        pauseCount += 1
        return true
    }

    public mutating func resume(at date: Date = Date()) -> Int? {
        guard isPaused else {
            return nil
        }
        let elapsed: Int
        if let pausedAt {
            elapsed = max(0, Int(date.timeIntervalSince(pausedAt)))
        } else {
            elapsed = 0
        }
        isPaused = false
        reason = nil
        pausedAt = nil
        totalPausedSeconds += elapsed
        return elapsed
    }
}

public enum QuickPauseResumeError: Error, Equatable, Sendable {
    case alreadyPaused
    case notPaused
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .alreadyPaused:
            return "The game is already paused."
        case .notPaused:
            return "The game is not currently paused."
        case .unsupportedSchemaVersion(let version):
            return "Saved pause state uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved pause state could not be read."
        }
    }
}

public protocol QuickPauseResumeStore {
    func load() throws -> QuickPauseResumeSnapshot?
    func save(_ snapshot: QuickPauseResumeSnapshot) throws
    func clear()
}

public final class InMemoryQuickPauseResumeStore: QuickPauseResumeStore {
    private var stored: QuickPauseResumeSnapshot?

    public init(initialSnapshot: QuickPauseResumeSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> QuickPauseResumeSnapshot? {
        stored
    }

    public func save(_ snapshot: QuickPauseResumeSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsQuickPauseResumeStore: QuickPauseResumeStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.quick_pause.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> QuickPauseResumeSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: QuickPauseResumeSnapshot
        do {
            decoded = try decoder.decode(QuickPauseResumeSnapshot.self, from: data)
        } catch {
            throw QuickPauseResumeError.corruptedData
        }
        guard decoded.schemaVersion == QuickPauseResumeSnapshot.currentSchemaVersion else {
            throw QuickPauseResumeError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: QuickPauseResumeSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class QuickPauseResumeController {
    private let store: QuickPauseResumeStore
    public private(set) var snapshot: QuickPauseResumeSnapshot
    public private(set) var lastError: QuickPauseResumeError?

    public init(store: QuickPauseResumeStore = UserDefaultsQuickPauseResumeStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? QuickPauseResumeSnapshot()
            self.lastError = nil
        } catch let error as QuickPauseResumeError {
            self.snapshot = QuickPauseResumeSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = QuickPauseResumeSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func pause(reason: GamePauseReason = .userRequested, at date: Date = Date()) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        var next = snapshot
        guard next.pause(reason: reason, at: date) else {
            lastError = .alreadyPaused
            return false
        }
        return persist(next)
    }

    @discardableResult
    public func resume(at date: Date = Date()) -> Int? {
        guard lastError != .corruptedData else {
            return nil
        }
        var next = snapshot
        guard let elapsed = next.resume(at: date) else {
            lastError = .notPaused
            return nil
        }
        return persist(next) ? elapsed : nil
    }

    public func clearError() {
        guard lastError != .corruptedData else {
            return
        }
        lastError = nil
    }

    public func reset() {
        store.clear()
        snapshot = QuickPauseResumeSnapshot()
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: QuickPauseResumeSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as QuickPauseResumeError {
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
public struct QuickPauseOverlayCardView: View {
    public enum VisualState: Equatable, Sendable {
        case playing
        case paused
    }

    public let snapshot: QuickPauseResumeSnapshot
    public let onResume: (() -> Void)?

    public init(
        snapshot: QuickPauseResumeSnapshot,
        onResume: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onResume = onResume
    }

    public var visualState: VisualState {
        snapshot.isPaused ? .paused : .playing
    }

    public var headlineText: String {
        snapshot.reason?.displayTitle ?? (snapshot.isPaused ? "Paused" : "Playing")
    }

    public var accessibilitySummary: String {
        "\(headlineText), pauses \(snapshot.pauseCount), \(snapshot.totalPausedSeconds) seconds total"
    }

    public var accessibilityHint: String {
        snapshot.isPaused
            ? "Use Resume to continue the game"
            : "Game is currently active"
    }

    public var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(headlineText)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                Text("Pauses \(snapshot.pauseCount) · \(snapshot.totalPausedSeconds)s total")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer()
            if snapshot.isPaused, let onResume {
                Button("Resume", action: onResume)
                    .font(.caption.weight(.bold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.accentColor.opacity(0.18))
                    .foregroundColor(.accentColor)
                    .clipShape(Capsule())
                    .accessibilityLabel("Resume game")
            }
        }
        .padding(12)
        .background(visualState == .paused ? Color.orange.opacity(0.10) : Color.secondary.opacity(0.08))
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct QuickPauseErrorBannerView: View {
    public let error: QuickPauseResumeError
    public let onReset: (() -> Void)?

    public init(error: QuickPauseResumeError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Pause state error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore pause state"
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
                    .accessibilityLabel("Reset pause state")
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
