import Foundation

public enum MilestoneRewardChestTier: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case bronze
    case silver
    case gold
    case platinum

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .bronze:
            return "Bronze Chest"
        case .silver:
            return "Silver Chest"
        case .gold:
            return "Gold Chest"
        case .platinum:
            return "Platinum Chest"
        }
    }

    public var requiredPoints: Int {
        switch self {
        case .bronze:
            return 100
        case .silver:
            return 300
        case .gold:
            return 700
        case .platinum:
            return 1500
        }
    }

    public var coinReward: Int {
        switch self {
        case .bronze:
            return 50
        case .silver:
            return 150
        case .gold:
            return 350
        case .platinum:
            return 800
        }
    }
}

public struct MilestoneRewardChestSnapshot: Codable, Equatable, Sendable {
    public let points: Int
    public let claimedTiers: Set<MilestoneRewardChestTier>
    public let totalCoinsClaimed: Int

    public init(
        points: Int = 0,
        claimedTiers: Set<MilestoneRewardChestTier> = [],
        totalCoinsClaimed: Int = 0
    ) {
        self.points = max(0, points)
        self.claimedTiers = claimedTiers
        self.totalCoinsClaimed = max(0, totalCoinsClaimed)
    }

    public func isUnlocked(_ tier: MilestoneRewardChestTier) -> Bool {
        points >= tier.requiredPoints
    }

    public func isClaimable(_ tier: MilestoneRewardChestTier) -> Bool {
        isUnlocked(tier) && !claimedTiers.contains(tier)
    }

    public var claimableTiers: [MilestoneRewardChestTier] {
        MilestoneRewardChestTier.allCases.filter { isClaimable($0) }
    }

    public var allClaimed: Bool {
        claimedTiers.count == MilestoneRewardChestTier.allCases.count
    }

    public func progressRatio(for tier: MilestoneRewardChestTier) -> Double {
        guard tier.requiredPoints > 0 else {
            return 1.0
        }
        return min(1.0, max(0.0, Double(points) / Double(tier.requiredPoints)))
    }
}

public enum MilestoneRewardChestError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidPoints
    case tierLocked
    case alreadyClaimed
    case overflow

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Milestone reward chests could not be loaded."
        case .saveFailed:
            return "Milestone reward chests could not be saved."
        case .invalidPoints:
            return "Points delta must not be negative."
        case .tierLocked:
            return "Earn more points to unlock this chest."
        case .alreadyClaimed:
            return "This chest has already been claimed."
        case .overflow:
            return "Reward total exceeds the supported maximum."
        }
    }
}

public protocol MilestoneRewardChestStore: AnyObject {
    func load() throws -> MilestoneRewardChestSnapshot?
    func save(_ snapshot: MilestoneRewardChestSnapshot) throws
    func clear()
}

public final class InMemoryMilestoneRewardChestStore: MilestoneRewardChestStore {
    private var snapshot: MilestoneRewardChestSnapshot?

    public init(initialSnapshot: MilestoneRewardChestSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MilestoneRewardChestSnapshot? {
        snapshot
    }

    public func save(_ snapshot: MilestoneRewardChestSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsMilestoneRewardChestStore: MilestoneRewardChestStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.milestone_reward_chest.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MilestoneRewardChestSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            let decoded = try decoder.decode(MilestoneRewardChestSnapshot.self, from: data)
            guard decoded.points >= 0,
                  decoded.totalCoinsClaimed >= 0,
                  decoded.claimedTiers.allSatisfy({ decoded.points >= $0.requiredPoints }) else {
                throw MilestoneRewardChestError.corruptedData
            }
            return decoded
        } catch let error as MilestoneRewardChestError {
            throw error
        } catch {
            throw MilestoneRewardChestError.corruptedData
        }
    }

    public func save(_ snapshot: MilestoneRewardChestSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MilestoneRewardChestError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MilestoneRewardChestController {
    private let store: MilestoneRewardChestStore
    public private(set) var snapshot: MilestoneRewardChestSnapshot
    public private(set) var lastError: MilestoneRewardChestError?

    public init(store: MilestoneRewardChestStore = InMemoryMilestoneRewardChestStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? MilestoneRewardChestSnapshot()
            self.lastError = nil
        } catch let error as MilestoneRewardChestError {
            self.snapshot = MilestoneRewardChestSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MilestoneRewardChestSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func addPoints(_ delta: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard delta >= 0 else {
            lastError = .invalidPoints
            return false
        }
        guard delta > 0 else {
            return false
        }
        let (nextPoints, overflow) = snapshot.points.addingReportingOverflow(delta)
        guard !overflow else {
            lastError = .overflow
            return false
        }
        return persist(MilestoneRewardChestSnapshot(
            points: nextPoints,
            claimedTiers: snapshot.claimedTiers,
            totalCoinsClaimed: snapshot.totalCoinsClaimed
        ))
    }

    @discardableResult
    public func claimChest(_ tier: MilestoneRewardChestTier) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard !snapshot.claimedTiers.contains(tier) else {
            lastError = .alreadyClaimed
            return false
        }
        guard snapshot.isUnlocked(tier) else {
            lastError = .tierLocked
            return false
        }
        let (nextCoins, overflow) = snapshot.totalCoinsClaimed.addingReportingOverflow(tier.coinReward)
        guard !overflow else {
            lastError = .overflow
            return false
        }
        var updatedClaimed = snapshot.claimedTiers
        updatedClaimed.insert(tier)
        return persist(MilestoneRewardChestSnapshot(
            points: snapshot.points,
            claimedTiers: updatedClaimed,
            totalCoinsClaimed: nextCoins
        ))
    }

    public func reset() {
        store.clear()
        snapshot = MilestoneRewardChestSnapshot()
        lastError = nil
    }

    private func persist(_ updated: MilestoneRewardChestSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard updated != snapshot else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MilestoneRewardChestError {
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

public enum MilestoneRewardChestVisualState: String, Equatable, Sendable {
    case locked
    case claimable
    case allClaimed
}

@available(macOS 11.0, iOS 14.0, *)
public struct MilestoneRewardChestCardView: View {
    public let snapshot: MilestoneRewardChestSnapshot
    public let onClaim: ((MilestoneRewardChestTier) -> Void)?

    public init(
        snapshot: MilestoneRewardChestSnapshot,
        onClaim: ((MilestoneRewardChestTier) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onClaim = onClaim
    }

    public var visualState: MilestoneRewardChestVisualState {
        if snapshot.allClaimed {
            return .allClaimed
        }
        return snapshot.claimableTiers.isEmpty ? .locked : .claimable
    }

    public var accessibilitySummary: String {
        "\(snapshot.points) milestone points, \(snapshot.claimableTiers.count) chests ready to claim"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Milestone Reward Chests")
                .font(.headline)
            Text("Points: \(snapshot.points) · Claimed Coins: \(snapshot.totalCoinsClaimed)")
                .font(.caption)
                .foregroundColor(.secondary)
            ForEach(MilestoneRewardChestTier.allCases) { tier in
                HStack {
                    Text("\(tier.displayName) (\(tier.requiredPoints) pts)")
                        .font(.caption)
                    Spacer()
                    if snapshot.claimedTiers.contains(tier) {
                        Text("Claimed")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    } else if snapshot.isClaimable(tier), let onClaim {
                        Button("Claim \(tier.coinReward)") {
                            onClaim(tier)
                        }
                        .accessibilityLabel("Claim \(tier.displayName)")
                    } else {
                        Text("\(Int(snapshot.progressRatio(for: tier) * 100))%")
                            .font(.caption2)
                    }
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MilestoneRewardChestErrorBannerView: View {
    public let error: MilestoneRewardChestError
    public let onReset: () -> Void

    public init(error: MilestoneRewardChestError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset milestone reward chests")
        }
        .padding(10)
    }
}
#endif
