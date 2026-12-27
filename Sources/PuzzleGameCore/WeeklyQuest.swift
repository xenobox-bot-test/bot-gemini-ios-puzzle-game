import Foundation

public enum WeeklyQuestMetric: String, Equatable, Codable, Sendable {
    case scoreTotal
    case mergeCount
    case gamesCompleted
}

public struct WeeklyQuestItem: Equatable, Codable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let metric: WeeklyQuestMetric
    public let targetValue: Int
    public let rewardCoins: Int
    public private(set) var progressValue: Int
    public private(set) var isClaimed: Bool

    public init(
        id: String,
        title: String,
        metric: WeeklyQuestMetric,
        targetValue: Int,
        rewardCoins: Int,
        progressValue: Int = 0,
        isClaimed: Bool = false
    ) {
        self.id = id
        self.title = title
        self.metric = metric
        self.targetValue = max(1, targetValue)
        self.rewardCoins = max(0, rewardCoins)
        self.progressValue = min(self.targetValue, max(0, progressValue))
        self.isClaimed = isClaimed
    }

    public var isCompleted: Bool {
        progressValue >= targetValue
    }

    public var completionRatio: Double {
        Double(progressValue) / Double(targetValue)
    }

    public mutating func addProgress(_ delta: Int) {
        guard delta > 0 else {
            return
        }
        progressValue = min(targetValue, progressValue + delta)
    }

    public mutating func markClaimed() {
        isClaimed = true
    }

    public static let defaultQuests: [WeeklyQuestItem] = [
        WeeklyQuestItem(
            id: "weekly.score.10000",
            title: "Score 10,000 points",
            metric: .scoreTotal,
            targetValue: 10_000,
            rewardCoins: 120
        ),
        WeeklyQuestItem(
            id: "weekly.merges.250",
            title: "Make 250 merges",
            metric: .mergeCount,
            targetValue: 250,
            rewardCoins: 100
        ),
        WeeklyQuestItem(
            id: "weekly.games.10",
            title: "Finish 10 games",
            metric: .gamesCompleted,
            targetValue: 10,
            rewardCoins: 150
        )
    ]
}

public enum WeeklyQuestCalendar {
    public static func weekKey(for date: Date) -> String {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        let year = components.yearForWeekOfYear ?? 1970
        let week = components.weekOfYear ?? 1
        return String(format: "%04d-W%02d", year, week)
    }
}

public struct WeeklyQuestSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var weekKey: String
    public private(set) var quests: [WeeklyQuestItem]

    public init(
        schemaVersion: Int = WeeklyQuestSnapshot.currentSchemaVersion,
        weekKey: String = WeeklyQuestCalendar.weekKey(for: Date()),
        quests: [WeeklyQuestItem] = WeeklyQuestItem.defaultQuests
    ) {
        self.schemaVersion = schemaVersion
        self.weekKey = weekKey
        self.quests = quests
    }

    public var completedCount: Int {
        quests.filter { $0.isCompleted }.count
    }

    public var claimedCount: Int {
        quests.filter { $0.isClaimed }.count
    }

    public mutating func rolloverIfNeeded(for date: Date) {
        let currentWeek = WeeklyQuestCalendar.weekKey(for: date)
        guard currentWeek > weekKey else {
            return
        }
        weekKey = currentWeek
        quests = WeeklyQuestItem.defaultQuests
    }

    public mutating func recordProgress(
        metric: WeeklyQuestMetric,
        delta: Int,
        on date: Date = Date()
    ) {
        rolloverIfNeeded(for: date)
        guard delta > 0 else {
            return
        }
        for index in quests.indices where quests[index].metric == metric {
            quests[index].addProgress(delta)
        }
    }

    public mutating func claimReward(
        questID: String,
        on date: Date = Date()
    ) -> Result<Int, WeeklyQuestError> {
        rolloverIfNeeded(for: date)
        guard let index = quests.firstIndex(where: { $0.id == questID }) else {
            return .failure(.questNotFound)
        }
        guard quests[index].isCompleted else {
            return .failure(.questIncomplete)
        }
        guard !quests[index].isClaimed else {
            return .failure(.questAlreadyClaimed)
        }
        quests[index].markClaimed()
        return .success(quests[index].rewardCoins)
    }
}

public enum WeeklyQuestError: Error, Equatable, Sendable {
    case questNotFound
    case questIncomplete
    case questAlreadyClaimed
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .questNotFound:
            return "That weekly quest could not be found."
        case .questIncomplete:
            return "Finish the quest target before claiming its reward."
        case .questAlreadyClaimed:
            return "That weekly quest reward has already been claimed."
        case .unsupportedSchemaVersion(let version):
            return "Saved weekly quests use an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved weekly quests could not be read."
        }
    }
}

public protocol WeeklyQuestStore {
    func load() throws -> WeeklyQuestSnapshot?
    func save(_ snapshot: WeeklyQuestSnapshot) throws
    func clear()
}

public final class InMemoryWeeklyQuestStore: WeeklyQuestStore {
    private var stored: WeeklyQuestSnapshot?

    public init(initialSnapshot: WeeklyQuestSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> WeeklyQuestSnapshot? {
        stored
    }

    public func save(_ snapshot: WeeklyQuestSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsWeeklyQuestStore: WeeklyQuestStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.weekly_quests.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> WeeklyQuestSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: WeeklyQuestSnapshot
        do {
            decoded = try decoder.decode(WeeklyQuestSnapshot.self, from: data)
        } catch {
            throw WeeklyQuestError.corruptedData
        }
        guard decoded.schemaVersion == WeeklyQuestSnapshot.currentSchemaVersion else {
            throw WeeklyQuestError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: WeeklyQuestSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class WeeklyQuestController {
    private let store: WeeklyQuestStore
    public private(set) var snapshot: WeeklyQuestSnapshot
    public private(set) var lastError: WeeklyQuestError?

    public init(
        store: WeeklyQuestStore = UserDefaultsWeeklyQuestStore(),
        referenceDate: Date = Date()
    ) {
        self.store = store
        do {
            if var loaded = try store.load() {
                loaded.rolloverIfNeeded(for: referenceDate)
                self.snapshot = loaded
            } else {
                self.snapshot = WeeklyQuestSnapshot(weekKey: WeeklyQuestCalendar.weekKey(for: referenceDate))
            }
            self.lastError = nil
        } catch let error as WeeklyQuestError {
            self.snapshot = WeeklyQuestSnapshot(weekKey: WeeklyQuestCalendar.weekKey(for: referenceDate))
            self.lastError = error
        } catch {
            self.snapshot = WeeklyQuestSnapshot(weekKey: WeeklyQuestCalendar.weekKey(for: referenceDate))
            self.lastError = .corruptedData
        }
    }

    public func record(metric: WeeklyQuestMetric, delta: Int, on date: Date = Date()) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.recordProgress(metric: metric, delta: delta, on: date)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    @discardableResult
    public func claim(questID: String, on date: Date = Date()) -> Int? {
        guard lastError != .corruptedData else {
            return nil
        }
        var next = snapshot
        switch next.claimReward(questID: questID, on: date) {
        case .success(let coins):
            return persist(next) ? coins : nil
        case .failure(let error):
            lastError = error
            return nil
        }
    }

    public func clearError() {
        guard lastError != .corruptedData else {
            return
        }
        lastError = nil
    }

    public func reset(referenceDate: Date = Date()) {
        store.clear()
        snapshot = WeeklyQuestSnapshot(weekKey: WeeklyQuestCalendar.weekKey(for: referenceDate))
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: WeeklyQuestSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as WeeklyQuestError {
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
public struct WeeklyQuestCardView: View {
    public enum VisualState: Equatable {
        case inProgress
        case claimable
        case completed
    }

    public let snapshot: WeeklyQuestSnapshot
    public let onClaim: ((String) -> Void)?

    public init(
        snapshot: WeeklyQuestSnapshot,
        onClaim: ((String) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onClaim = onClaim
    }

    public var claimableCount: Int {
        snapshot.quests.filter { $0.isCompleted && !$0.isClaimed }.count
    }

    public var visualState: VisualState {
        if claimableCount > 0 {
            return .claimable
        }
        if !snapshot.quests.isEmpty && snapshot.quests.allSatisfy(\.isClaimed) {
            return .completed
        }
        return .inProgress
    }

    public var headerSummary: String {
        "\(snapshot.completedCount)/\(snapshot.quests.count) done"
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .claimable:
            let noun = claimableCount == 1 ? "reward" : "rewards"
            return "Weekly quests: \(snapshot.completedCount) of \(snapshot.quests.count) completed, \(claimableCount) \(noun) ready to claim"
        case .completed:
            return "Weekly quests: all \(snapshot.quests.count) quests completed and claimed"
        case .inProgress:
            return "Weekly quests: \(snapshot.completedCount) of \(snapshot.quests.count) completed"
        }
    }

    public var accessibilityHint: String {
        switch visualState {
        case .claimable:
            return "Use Claim to collect completed weekly quest rewards"
        case .completed:
            return "Return next week for new weekly quests"
        case .inProgress:
            return "Complete weekly quest targets to earn coin rewards"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Weekly Quests · \(snapshot.weekKey)")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                Spacer()
                Text(headerSummary)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
            }
            ForEach(snapshot.quests) { quest in
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(quest.title)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.primary)
                        Text("\(quest.progressValue)/\(quest.targetValue) · +\(quest.rewardCoins) coins")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    if let onClaim {
                        Button(quest.isClaimed ? "Claimed" : "Claim") {
                            onClaim(quest.id)
                        }
                        .font(.caption2.weight(.bold))
                        .buttonStyle(PlainButtonStyle())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            quest.isCompleted && !quest.isClaimed
                                ? Color.green.opacity(0.20)
                                : Color.secondary.opacity(0.12)
                        )
                        .foregroundColor(quest.isCompleted && !quest.isClaimed ? .green : .secondary)
                        .clipShape(Capsule())
                        .disabled(!quest.isCompleted || quest.isClaimed)
                    }
                }
            }
        }
        .padding(12)
        .background(visualState == .claimable ? Color.green.opacity(0.08) : Color.secondary.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    visualState == .claimable ? Color.green.opacity(0.35) : Color.clear,
                    lineWidth: 1
                )
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct WeeklyQuestErrorBannerView: View {
    public let error: WeeklyQuestError
    public let onReset: (() -> Void)?

    public init(error: WeeklyQuestError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Weekly quests error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore weekly quests"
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
                    .accessibilityLabel("Reset weekly quests")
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
