import Foundation

public enum TileMilestoneID: Int, CaseIterable, Codable, Comparable, Identifiable, Sendable {
    case tile256 = 256
    case tile512 = 512
    case tile1024 = 1024
    case tile2048 = 2048
    case tile4096 = 4096
    case tile8192 = 8192

    public var id: Int {
        rawValue
    }

    public var displayTitle: String {
        "\(rawValue)"
    }

    public var subtitle: String {
        switch self {
        case .tile256:
            return "Reach the 256 tile"
        case .tile512:
            return "Reach the 512 tile"
        case .tile1024:
            return "Halfway to the classic goal"
        case .tile2048:
            return "Master the classic 2048 tile"
        case .tile4096:
            return "Break into endless territory"
        case .tile8192:
            return "Achieve the 8192 grandmaster tile"
        }
    }

    public var accessibilityTitle: String {
        "Tile \(rawValue)"
    }

    public static func < (lhs: TileMilestoneID, rhs: TileMilestoneID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public struct TileMilestoneRecord: Equatable, Codable, Sendable {
    public let milestone: TileMilestoneID
    public let reachedAt: Date
    public let bestScoreAtReach: Int
    public let boardSize: BoardSizeOption

    public init(
        milestone: TileMilestoneID,
        reachedAt: Date,
        bestScoreAtReach: Int,
        boardSize: BoardSizeOption
    ) {
        self.milestone = milestone
        self.reachedAt = reachedAt
        self.bestScoreAtReach = max(0, bestScoreAtReach)
        self.boardSize = boardSize
    }
}

public struct TileMilestoneSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var records: [TileMilestoneID: TileMilestoneRecord]

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case recordsByValue
    }

    public init(
        schemaVersion: Int = TileMilestoneSnapshot.currentSchemaVersion,
        records: [TileMilestoneID: TileMilestoneRecord] = [:]
    ) {
        self.schemaVersion = schemaVersion
        self.records = records
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let version = try container.decode(Int.self, forKey: .schemaVersion)
        let rawRecords = try container.decode([String: TileMilestoneRecord].self, forKey: .recordsByValue)
        var mapped: [TileMilestoneID: TileMilestoneRecord] = [:]
        for (key, value) in rawRecords {
            if let intKey = Int(key), let id = TileMilestoneID(rawValue: intKey) {
                mapped[id] = value
            }
        }
        self.schemaVersion = version
        self.records = mapped
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        var rawRecords: [String: TileMilestoneRecord] = [:]
        for (id, record) in records {
            rawRecords[String(id.rawValue)] = record
        }
        try container.encode(rawRecords, forKey: .recordsByValue)
    }

    public var reachedCount: Int {
        records.count
    }

    public var totalCount: Int {
        TileMilestoneID.allCases.count
    }

    public var progressRatio: Double {
        guard totalCount > 0 else {
            return 0
        }
        return Double(reachedCount) / Double(totalCount)
    }

    public var isAllReached: Bool {
        totalCount > 0 && reachedCount >= totalCount
    }

    public func isReached(_ id: TileMilestoneID) -> Bool {
        records[id] != nil
    }

    public var highestReachedMilestone: TileMilestoneID? {
        records.keys.max()
    }

    public var nextUnreachedMilestone: TileMilestoneID? {
        TileMilestoneID.allCases.first { !isReached($0) }
    }

    @discardableResult
    public mutating func recordIfReached(
        highestTile: Int,
        score: Int,
        boardSize: BoardSizeOption,
        at date: Date = Date()
    ) -> [TileMilestoneID] {
        guard highestTile > 0 else {
            return []
        }
        let clampedScore = max(0, score)
        var newlyReached: [TileMilestoneID] = []
        for id in TileMilestoneID.allCases where highestTile >= id.rawValue {
            if let existing = records[id] {
                if clampedScore > existing.bestScoreAtReach {
                    records[id] = TileMilestoneRecord(
                        milestone: id,
                        reachedAt: existing.reachedAt,
                        bestScoreAtReach: clampedScore,
                        boardSize: existing.boardSize
                    )
                }
            } else {
                records[id] = TileMilestoneRecord(
                    milestone: id,
                    reachedAt: date,
                    bestScoreAtReach: clampedScore,
                    boardSize: boardSize
                )
                newlyReached.append(id)
            }
        }
        return newlyReached
    }
}

public struct TileMilestoneTracker: Equatable, Sendable {
    public private(set) var snapshot: TileMilestoneSnapshot

    public init(snapshot: TileMilestoneSnapshot = TileMilestoneSnapshot()) {
        self.snapshot = snapshot
    }

    @discardableResult
    public mutating func evaluate(
        board: GameBoard,
        boardSize: BoardSizeOption,
        now: Date = Date()
    ) -> [TileMilestoneID] {
        let highest = GameBoardSummary.from(board: board).highestTile
        return snapshot.recordIfReached(
            highestTile: highest,
            score: board.score,
            boardSize: boardSize,
            at: now
        )
    }
}

public enum TileMilestoneStoreError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .unsupportedSchemaVersion(let version):
            return "Saved tile milestones use an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved tile milestones could not be read."
        }
    }
}

public protocol TileMilestoneStore {
    func load() throws -> TileMilestoneSnapshot?
    func save(_ snapshot: TileMilestoneSnapshot) throws
    func clear()
}

public final class InMemoryTileMilestoneStore: TileMilestoneStore {
    private var storedSnapshot: TileMilestoneSnapshot?

    public init(initialSnapshot: TileMilestoneSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> TileMilestoneSnapshot? {
        storedSnapshot
    }

    public func save(_ snapshot: TileMilestoneSnapshot) throws {
        storedSnapshot = snapshot
    }

    public func clear() {
        storedSnapshot = nil
    }
}

public final class UserDefaultsTileMilestoneStore: TileMilestoneStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game_tile_milestones_v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func load() throws -> TileMilestoneSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: TileMilestoneSnapshot
        do {
            decoded = try decoder.decode(TileMilestoneSnapshot.self, from: data)
        } catch {
            throw TileMilestoneStoreError.corruptedData
        }
        guard decoded.schemaVersion == TileMilestoneSnapshot.currentSchemaVersion else {
            throw TileMilestoneStoreError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: TileMilestoneSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct TileMilestoneSummaryView: View {
    public let snapshot: TileMilestoneSnapshot

    public init(snapshot: TileMilestoneSnapshot) {
        self.snapshot = snapshot
    }

    public var clampedProgressRatio: Double {
        min(1.0, max(0.0, snapshot.progressRatio))
    }

    public var completionPercentage: Int {
        Int((clampedProgressRatio * 100.0).rounded())
    }

    public var headerText: String {
        "\(snapshot.reachedCount)/\(snapshot.totalCount) Reached"
    }

    public var completionBadgeText: String {
        snapshot.isAllReached ? "Complete" : "\(completionPercentage)%"
    }

    public var accentColor: Color {
        if snapshot.isAllReached {
            return .green
        }
        return snapshot.reachedCount > 0 ? .blue : .secondary
    }

    public var cardBorderWidth: CGFloat {
        snapshot.isAllReached ? 1.5 : 1
    }

    public var cardBorderColor: Color {
        snapshot.isAllReached ? Color.green.opacity(0.55) : Color.secondary.opacity(0.2)
    }

    public var accessibilitySummary: String {
        if snapshot.reachedCount == 0 {
            return "Tile milestones, 0 of \(snapshot.totalCount) reached"
        }
        if snapshot.isAllReached {
            return "Tile milestones, all \(snapshot.totalCount) reached"
        }
        return "Tile milestones, \(snapshot.reachedCount) of \(snapshot.totalCount) reached, \(completionPercentage)%"
    }

    public func statusSystemImage(for id: TileMilestoneID) -> String {
        snapshot.isReached(id) ? "checkmark.circle.fill" : "circle"
    }

    public func rowAccessibilityLabel(for id: TileMilestoneID) -> String {
        if let record = snapshot.records[id] {
            return "\(id.accessibilityTitle), reached, best score \(record.bestScoreAtReach), \(record.boardSize.label)"
        }
        return "\(id.accessibilityTitle), not reached yet. \(id.subtitle)"
    }

    public func rowAccessibilityHint(for id: TileMilestoneID) -> String {
        snapshot.isReached(id)
            ? "Milestone completed"
            : "Merge tiles to reach \(id.displayTitle)"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.isAllReached ? "flag.checkered" : "flag")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(accentColor)
                    .padding(5)
                    .background(accentColor.opacity(0.14))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                Text("Tile Milestones")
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
            ForEach(TileMilestoneID.allCases) { id in
                let record = snapshot.records[id]
                let reached = record != nil
                HStack(spacing: 10) {
                    Image(systemName: statusSystemImage(for: id))
                        .foregroundColor(reached ? .green : .secondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(id.displayTitle)
                            .font(.subheadline.weight(reached ? .semibold : .regular))
                            .foregroundColor(reached ? .primary : .secondary)
                            .lineLimit(1)
                        Text(id.subtitle)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    Spacer(minLength: 4)
                    if let record {
                        Text("\(record.bestScoreAtReach) · \(record.boardSize.label)")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(reached ? Color.green.opacity(0.08) : Color.clear)
                .cornerRadius(8)
                .opacity(reached ? 1.0 : 0.72)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text(rowAccessibilityLabel(for: id)))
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
