import Foundation

public enum VoiceOverVerbosity: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case off
    case minimal
    case standard
    case detailed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .minimal:
            return "Minimal"
        case .standard:
            return "Standard"
        case .detailed:
            return "Detailed"
        }
    }

    public var defaultAnnounceScoreDelta: Bool {
        switch self {
        case .off, .minimal:
            return false
        case .standard, .detailed:
            return true
        }
    }

    public var defaultAnnounceComboCount: Bool {
        switch self {
        case .off, .minimal:
            return false
        case .standard, .detailed:
            return true
        }
    }

    public var defaultAnnounceInvalidMoves: Bool {
        switch self {
        case .off:
            return false
        case .minimal, .standard, .detailed:
            return true
        }
    }

    public var defaultAnnounceMilestones: Bool {
        switch self {
        case .off:
            return false
        case .minimal, .standard, .detailed:
            return true
        }
    }
}

public enum VoiceOverAnnouncementEvent: Equatable, Sendable {
    case moveCompleted(direction: String, mergedCount: Int, scoreDelta: Int, comboCount: Int)
    case invalidMove(direction: String)
    case milestoneReached(tileValue: Int)
}

public enum VoiceOverAnnouncementProfileBounds {
    public static let minCooldownMs: Int = 0
    public static let maxCooldownMs: Int = 3_000
    public static let defaultCooldownMs: Int = 250

    public static func isValidCooldownMs(_ value: Int) -> Bool {
        value >= minCooldownMs && value <= maxCooldownMs
    }
}

public struct VoiceOverAnnouncementProfileSnapshot: Codable, Equatable, Sendable {
    public let verbosity: VoiceOverVerbosity
    public let announceScoreDelta: Bool
    public let announceComboCount: Bool
    public let announceInvalidMoves: Bool
    public let announceMilestones: Bool
    public let cooldownMs: Int

    public init(
        verbosity: VoiceOverVerbosity = .standard,
        announceScoreDelta: Bool = true,
        announceComboCount: Bool = true,
        announceInvalidMoves: Bool = true,
        announceMilestones: Bool = true,
        cooldownMs: Int = VoiceOverAnnouncementProfileBounds.defaultCooldownMs
    ) {
        self.verbosity = verbosity
        self.announceScoreDelta = announceScoreDelta
        self.announceComboCount = announceComboCount
        self.announceInvalidMoves = announceInvalidMoves
        self.announceMilestones = announceMilestones
        self.cooldownMs = cooldownMs
    }

    public static func preset(for verbosity: VoiceOverVerbosity, cooldownMs: Int = VoiceOverAnnouncementProfileBounds.defaultCooldownMs) -> VoiceOverAnnouncementProfileSnapshot {
        VoiceOverAnnouncementProfileSnapshot(
            verbosity: verbosity,
            announceScoreDelta: verbosity.defaultAnnounceScoreDelta,
            announceComboCount: verbosity.defaultAnnounceComboCount,
            announceInvalidMoves: verbosity.defaultAnnounceInvalidMoves,
            announceMilestones: verbosity.defaultAnnounceMilestones,
            cooldownMs: cooldownMs
        )
    }

    public var isValid: Bool {
        guard VoiceOverAnnouncementProfileBounds.isValidCooldownMs(cooldownMs) else {
            return false
        }
        if verbosity == .off {
            return !announceScoreDelta && !announceComboCount && !announceInvalidMoves && !announceMilestones
        }
        return true
    }

    public func formatAnnouncement(for event: VoiceOverAnnouncementEvent) -> String? {
        guard verbosity != .off else {
            return nil
        }

        switch event {
        case .invalidMove(let direction):
            guard announceInvalidMoves else {
                return nil
            }
            let trimmed = direction.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                return "Blocked move."
            }
            return verbosity == .detailed
                ? "Cannot move \(trimmed). Board unchanged."
                : "Blocked \(trimmed)."

        case .milestoneReached(let tileValue):
            guard announceMilestones, tileValue > 0 else {
                return nil
            }
            return verbosity == .detailed
                ? "Milestone reached: tile \(tileValue) unlocked."
                : "Reached \(tileValue)."

        case .moveCompleted(let direction, let mergedCount, let scoreDelta, let comboCount):
            let trimmed = direction.trimmingCharacters(in: .whitespacesAndNewlines)
            let safeDirection = trimmed.isEmpty ? "move" : trimmed
            var parts: [String] = []

            if verbosity == .detailed {
                parts.append("Moved \(safeDirection)")
                if mergedCount > 0 {
                    parts.append("\(mergedCount) merged")
                } else {
                    parts.append("no merges")
                }
            } else {
                parts.append("Moved \(safeDirection)")
                if mergedCount > 0 && verbosity == .standard {
                    parts.append("\(mergedCount) merged")
                }
            }

            if announceScoreDelta && scoreDelta > 0 {
                parts.append("+\(scoreDelta) points")
            }

            if announceComboCount && comboCount >= 2 {
                parts.append("combo \(comboCount)x")
            }

            return parts.joined(separator: ", ") + "."
        }
    }
}

public enum VoiceOverAnnouncementProfileError: Error, Equatable, Sendable {
    case invalidCooldown
    case corruptedData
    case persistenceFailure

    public var message: String {
        switch self {
        case .invalidCooldown:
            return "Announcement cooldown must be between 0 and 3000 ms."
        case .corruptedData:
            return "Saved VoiceOver settings are corrupted. Reset to restore editing."
        case .persistenceFailure:
            return "Unable to save VoiceOver announcement settings."
        }
    }
}

public protocol VoiceOverAnnouncementProfileStore {
    func load() throws -> VoiceOverAnnouncementProfileSnapshot?
    func save(_ snapshot: VoiceOverAnnouncementProfileSnapshot) throws
    func clear() throws
}

public final class InMemoryVoiceOverAnnouncementProfileStore: VoiceOverAnnouncementProfileStore {
    private var stored: VoiceOverAnnouncementProfileSnapshot?
    public var shouldFailLoad: Bool = false
    public var shouldFailSave: Bool = false
    public var shouldFailClear: Bool = false
    public private(set) var saveCallCount: Int = 0

    public init(initial: VoiceOverAnnouncementProfileSnapshot? = nil) {
        self.stored = initial
    }

    public func load() throws -> VoiceOverAnnouncementProfileSnapshot? {
        if shouldFailLoad {
            throw VoiceOverAnnouncementProfileError.corruptedData
        }
        return stored
    }

    public func save(_ snapshot: VoiceOverAnnouncementProfileSnapshot) throws {
        if shouldFailSave {
            throw VoiceOverAnnouncementProfileError.persistenceFailure
        }
        guard snapshot.isValid else {
            throw VoiceOverAnnouncementProfileError.corruptedData
        }
        stored = snapshot
        saveCallCount += 1
    }

    public func clear() throws {
        if shouldFailClear {
            throw VoiceOverAnnouncementProfileError.persistenceFailure
        }
        stored = nil
    }
}

public final class UserDefaultsVoiceOverAnnouncementProfileStore: VoiceOverAnnouncementProfileStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle.voiceOverAnnouncementProfile.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> VoiceOverAnnouncementProfileSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        guard let decoded = try? decoder.decode(VoiceOverAnnouncementProfileSnapshot.self, from: data),
              decoded.isValid else {
            throw VoiceOverAnnouncementProfileError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: VoiceOverAnnouncementProfileSnapshot) throws {
        guard snapshot.isValid else {
            throw VoiceOverAnnouncementProfileError.corruptedData
        }
        guard let data = try? encoder.encode(snapshot) else {
            throw VoiceOverAnnouncementProfileError.persistenceFailure
        }
        userDefaults.set(data, forKey: key)
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class VoiceOverAnnouncementProfileController: ObservableObject {
    @Published public private(set) var snapshot: VoiceOverAnnouncementProfileSnapshot
    @Published public private(set) var lastError: VoiceOverAnnouncementProfileError?
    @Published public private(set) var lastAnnouncement: String?

    private let store: VoiceOverAnnouncementProfileStore
    private var lastAnnouncementTimeMs: Int64?

    public init(store: VoiceOverAnnouncementProfileStore = InMemoryVoiceOverAnnouncementProfileStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.lastError = nil
            } else {
                self.snapshot = VoiceOverAnnouncementProfileSnapshot()
                self.lastError = nil
            }
        } catch let error as VoiceOverAnnouncementProfileError {
            self.snapshot = VoiceOverAnnouncementProfileSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = VoiceOverAnnouncementProfileSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setVerbosity(_ verbosity: VoiceOverVerbosity) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = VoiceOverAnnouncementProfileSnapshot.preset(
            for: verbosity,
            cooldownMs: snapshot.cooldownMs
        )
        return persist(candidate)
    }

    @discardableResult
    public func setCooldownMs(_ cooldownMs: Int) -> Bool {
        guard ensureEditable() else { return false }
        guard VoiceOverAnnouncementProfileBounds.isValidCooldownMs(cooldownMs) else {
            lastError = .invalidCooldown
            return false
        }
        let candidate = VoiceOverAnnouncementProfileSnapshot(
            verbosity: snapshot.verbosity,
            announceScoreDelta: snapshot.announceScoreDelta,
            announceComboCount: snapshot.announceComboCount,
            announceInvalidMoves: snapshot.announceInvalidMoves,
            announceMilestones: snapshot.announceMilestones,
            cooldownMs: cooldownMs
        )
        return persist(candidate)
    }

    @discardableResult
    public func updateFlags(
        announceScoreDelta: Bool? = nil,
        announceComboCount: Bool? = nil,
        announceInvalidMoves: Bool? = nil,
        announceMilestones: Bool? = nil
    ) -> Bool {
        guard ensureEditable() else { return false }
        guard snapshot.verbosity != .off else {
            return true
        }
        let candidate = VoiceOverAnnouncementProfileSnapshot(
            verbosity: snapshot.verbosity,
            announceScoreDelta: announceScoreDelta ?? snapshot.announceScoreDelta,
            announceComboCount: announceComboCount ?? snapshot.announceComboCount,
            announceInvalidMoves: announceInvalidMoves ?? snapshot.announceInvalidMoves,
            announceMilestones: announceMilestones ?? snapshot.announceMilestones,
            cooldownMs: snapshot.cooldownMs
        )
        return persist(candidate)
    }

    @discardableResult
    public func recordEvent(_ event: VoiceOverAnnouncementEvent, atMillis nowMs: Int64) -> String? {
        guard let message = snapshot.formatAnnouncement(for: event) else {
            return nil
        }
        if let previous = lastAnnouncementTimeMs, nowMs >= previous {
            let (elapsed, overflow) = nowMs.subtractingReportingOverflow(previous)
            if !overflow && elapsed < Int64(snapshot.cooldownMs) {
                return nil
            }
        }
        lastAnnouncementTimeMs = nowMs
        lastAnnouncement = message
        return message
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = VoiceOverAnnouncementProfileSnapshot()
            lastError = nil
            lastAnnouncement = nil
            lastAnnouncementTimeMs = nil
            return true
        } catch let error as VoiceOverAnnouncementProfileError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }

    private func ensureEditable() -> Bool {
        if lastError == .corruptedData {
            return false
        }
        return true
    }

    private func persist(_ candidate: VoiceOverAnnouncementProfileSnapshot) -> Bool {
        guard candidate != snapshot else {
            lastError = nil
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as VoiceOverAnnouncementProfileError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct VoiceOverAnnouncementProfileErrorBannerView: View {
    public let error: VoiceOverAnnouncementProfileError
    public let onReset: () -> Void

    public init(error: VoiceOverAnnouncementProfileError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            if error == .corruptedData {
                Button("Reset", action: onReset)
                    .font(.footnote.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(8)
    }
}

public struct VoiceOverAnnouncementProfileCardView: View {
    @ObservedObject public var controller: VoiceOverAnnouncementProfileController

    public init(controller: VoiceOverAnnouncementProfileController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("VoiceOver Announcements")
                .font(.headline)

            if let error = controller.lastError {
                VoiceOverAnnouncementProfileErrorBannerView(error: error) {
                    controller.reset()
                }
            }

            Picker(
                "Verbosity",
                selection: Binding(
                    get: { controller.snapshot.verbosity },
                    set: { controller.setVerbosity($0) }
                )
            ) {
                ForEach(VoiceOverVerbosity.allCases) { level in
                    Text(level.displayName).tag(level)
                }
            }
            .pickerStyle(.segmented)

            Toggle(
                "Announce Score Delta",
                isOn: Binding(
                    get: { controller.snapshot.announceScoreDelta },
                    set: { controller.updateFlags(announceScoreDelta: $0) }
                )
            )
            .disabled(controller.snapshot.verbosity == .off)

            Toggle(
                "Announce Combo Count",
                isOn: Binding(
                    get: { controller.snapshot.announceComboCount },
                    set: { controller.updateFlags(announceComboCount: $0) }
                )
            )
            .disabled(controller.snapshot.verbosity == .off)

            Toggle(
                "Announce Invalid Moves",
                isOn: Binding(
                    get: { controller.snapshot.announceInvalidMoves },
                    set: { controller.updateFlags(announceInvalidMoves: $0) }
                )
            )
            .disabled(controller.snapshot.verbosity == .off)

            Toggle(
                "Announce Milestones",
                isOn: Binding(
                    get: { controller.snapshot.announceMilestones },
                    set: { controller.updateFlags(announceMilestones: $0) }
                )
            )
            .disabled(controller.snapshot.verbosity == .off)

            Stepper(
                "Cooldown: \(controller.snapshot.cooldownMs) ms",
                value: Binding(
                    get: { controller.snapshot.cooldownMs },
                    set: { controller.setCooldownMs($0) }
                ),
                in: VoiceOverAnnouncementProfileBounds.minCooldownMs...VoiceOverAnnouncementProfileBounds.maxCooldownMs,
                step: 50
            )
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
