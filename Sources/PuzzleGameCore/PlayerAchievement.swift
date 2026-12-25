import Foundation

public enum PlayerAchievementID: String, CaseIterable, Codable, Hashable, Sendable {
    case tile512
    case tile1024
    case tile2048
    case tile4096
    case firstEndless
    case comboMaster
    case dailyComplete

    public var title: String {
        switch self {
        case .tile512:
            return "512 Builder"
        case .tile1024:
            return "1024 Strategist"
        case .tile2048:
            return "2048 Champion"
        case .tile4096:
            return "4096 Legend"
        case .firstEndless:
            return "Beyond the Goal"
        case .comboMaster:
            return "Combo Master"
        case .dailyComplete:
            return "Daily Finisher"
        }
    }

    public var subtitle: String {
        switch self {
        case .tile512:
            return "Reach the 512 tile in a game."
        case .tile1024:
            return "Reach the 1024 tile in a game."
        case .tile2048:
            return "Reach the 2048 tile and win a game."
        case .tile4096:
            return "Reach the 4096 tile."
        case .firstEndless:
            return "Continue playing in Endless Mode after winning."
        case .comboMaster:
            return "Chain merges to hit the combo threshold."
        case .dailyComplete:
            return "Complete a Daily Challenge."
        }
    }
}

public struct PlayerAchievementRecord: Equatable, Codable, Sendable {
    public let id: PlayerAchievementID
    public let unlockedAt: Date

    public init(id: PlayerAchievementID, unlockedAt: Date) {
        self.id = id
        self.unlockedAt = unlockedAt
    }
}

public struct PlayerAchievementSnapshot: Equatable, Codable, Sendable {
    public private(set) var unlockedRecords: [PlayerAchievementID: PlayerAchievementRecord]

    public init(unlockedRecords: [PlayerAchievementID: PlayerAchievementRecord] = [:]) {
        self.unlockedRecords = unlockedRecords
    }

    public var totalCount: Int {
        PlayerAchievementID.allCases.count
    }

    public var unlockedCount: Int {
        unlockedRecords.count
    }

    public var progressRatio: Double {
        guard totalCount > 0 else {
            return 0
        }
        return Double(unlockedCount) / Double(totalCount)
    }

    public func isUnlocked(_ id: PlayerAchievementID) -> Bool {
        unlockedRecords[id] != nil
    }

    public var unlockedIDs: [PlayerAchievementID] {
        PlayerAchievementID.allCases.filter { isUnlocked($0) }
    }

    public var lockedIDs: [PlayerAchievementID] {
        PlayerAchievementID.allCases.filter { !isUnlocked($0) }
    }

    @discardableResult
    public mutating func unlock(_ id: PlayerAchievementID, at date: Date) -> Bool {
        guard unlockedRecords[id] == nil else {
            return false
        }
        unlockedRecords[id] = PlayerAchievementRecord(id: id, unlockedAt: date)
        return true
    }
}

public struct PlayerAchievementEvaluationInput: Equatable, Sendable {
    public let highestTile: Int
    public let isEndlessMode: Bool
    public let bestCombo: Int
    public let completedDailyChallenge: Bool

    public init(
        highestTile: Int = 0,
        isEndlessMode: Bool = false,
        bestCombo: Int = 0,
        completedDailyChallenge: Bool = false
    ) {
        self.highestTile = highestTile
        self.isEndlessMode = isEndlessMode
        self.bestCombo = bestCombo
        self.completedDailyChallenge = completedDailyChallenge
    }
}

public struct PlayerAchievementTracker: Equatable, Sendable {
    public private(set) var snapshot: PlayerAchievementSnapshot
    public let comboMasterThreshold: Int

    public init(
        snapshot: PlayerAchievementSnapshot = PlayerAchievementSnapshot(),
        comboMasterThreshold: Int = 5
    ) {
        self.snapshot = snapshot
        self.comboMasterThreshold = max(1, comboMasterThreshold)
    }

    @discardableResult
    public mutating func evaluate(
        _ input: PlayerAchievementEvaluationInput,
        now: Date = Date()
    ) -> [PlayerAchievementID] {
        var candidates: [PlayerAchievementID] = []
        if input.highestTile >= 512 { candidates.append(.tile512) }
        if input.highestTile >= 1024 { candidates.append(.tile1024) }
        if input.highestTile >= 2048 { candidates.append(.tile2048) }
        if input.highestTile >= 4096 { candidates.append(.tile4096) }
        if input.isEndlessMode { candidates.append(.firstEndless) }
        if input.bestCombo >= comboMasterThreshold { candidates.append(.comboMaster) }
        if input.completedDailyChallenge { candidates.append(.dailyComplete) }

        var newlyUnlocked: [PlayerAchievementID] = []
        for id in candidates {
            if snapshot.unlock(id, at: now) {
                newlyUnlocked.append(id)
            }
        }
        return newlyUnlocked
    }

    public mutating func reset() {
        snapshot = PlayerAchievementSnapshot()
    }

    public var summaryText: String {
        "\(snapshot.unlockedCount)/\(snapshot.totalCount) Achievements Unlocked"
    }
}

public protocol PlayerAchievementStore {
    func load() -> PlayerAchievementSnapshot
    func save(_ snapshot: PlayerAchievementSnapshot) throws
}

public final class InMemoryPlayerAchievementStore: PlayerAchievementStore {
    private var stored: PlayerAchievementSnapshot

    public init(initial: PlayerAchievementSnapshot = PlayerAchievementSnapshot()) {
        self.stored = initial
    }

    public func load() -> PlayerAchievementSnapshot {
        stored
    }

    public func save(_ snapshot: PlayerAchievementSnapshot) throws {
        stored = snapshot
    }
}

public final class UserDefaultsPlayerAchievementStore: PlayerAchievementStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.player_achievements.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()
    }

    public func load() -> PlayerAchievementSnapshot {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(PlayerAchievementSnapshot.self, from: data) else {
            return PlayerAchievementSnapshot()
        }
        return decoded
    }

    public func save(_ snapshot: PlayerAchievementSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct PlayerAchievementSummaryView: View {
    public let snapshot: PlayerAchievementSnapshot

    public init(snapshot: PlayerAchievementSnapshot) {
        self.snapshot = snapshot
    }

    public var headerText: String {
        "\(snapshot.unlockedCount)/\(snapshot.totalCount) Unlocked"
    }

    public var clampedProgressRatio: Double {
        min(1.0, max(0.0, snapshot.progressRatio))
    }

    public var completionPercentage: Int {
        Int((clampedProgressRatio * 100.0).rounded())
    }

    public var isAllUnlocked: Bool {
        snapshot.totalCount > 0 && snapshot.unlockedCount >= snapshot.totalCount
    }

    public var completionBadgeText: String {
        isAllUnlocked ? "Complete" : "\(completionPercentage)%"
    }

    public var accentColor: Color {
        if isAllUnlocked {
            return .green
        }
        return snapshot.unlockedCount > 0 ? .orange : .secondary
    }

    public var cardBorderWidth: CGFloat {
        isAllUnlocked ? 1.5 : 1
    }

    public var cardBorderColor: Color {
        isAllUnlocked ? Color.green.opacity(0.55) : Color.secondary.opacity(0.2)
    }

    public func statusSystemImage(for id: PlayerAchievementID) -> String {
        snapshot.isUnlocked(id) ? "checkmark.seal.fill" : "lock"
    }

    public var accessibilitySummary: String {
        if snapshot.unlockedCount == 0 {
            return "Achievements, 0 of \(snapshot.totalCount) unlocked, no achievements unlocked yet"
        }
        if isAllUnlocked {
            return "Achievements, all \(snapshot.totalCount) unlocked"
        }
        return "Achievements, \(snapshot.unlockedCount) of \(snapshot.totalCount) unlocked, \(completionPercentage)%"
    }

    public func accessibilityLabel(for id: PlayerAchievementID) -> String {
        let status = snapshot.isUnlocked(id) ? "unlocked" : "locked"
        return "\(id.title), \(status). \(id.subtitle)"
    }

    public func rowAccessibilityHint(for id: PlayerAchievementID) -> String {
        snapshot.isUnlocked(id)
            ? "Achievement unlocked"
            : "Keep playing to unlock this achievement"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: isAllUnlocked ? "trophy.fill" : "trophy")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(accentColor)
                    .padding(5)
                    .background(accentColor.opacity(0.14))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                Text("Achievements")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                Text(headerText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(completionBadgeText)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(accentColor.opacity(0.18))
                    .foregroundColor(accentColor)
                    .clipShape(Capsule())
            }
            ProgressView(value: clampedProgressRatio)
                .accentColor(accentColor)
                .accessibilityHidden(true)
            ForEach(PlayerAchievementID.allCases, id: \.self) { id in
                let unlocked = snapshot.isUnlocked(id)
                HStack(spacing: 10) {
                    Image(systemName: statusSystemImage(for: id))
                        .foregroundColor(unlocked ? .green : .secondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(id.title)
                            .font(.subheadline.weight(unlocked ? .semibold : .regular))
                            .foregroundColor(unlocked ? .primary : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text(id.subtitle)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                    Spacer()
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(unlocked ? Color.green.opacity(0.10) : Color.clear)
                .cornerRadius(8)
                .opacity(unlocked ? 1.0 : 0.72)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text(accessibilityLabel(for: id)))
                .accessibilityHint(Text(rowAccessibilityHint(for: id)))
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(cardBorderColor, lineWidth: cardBorderWidth)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}
#endif
