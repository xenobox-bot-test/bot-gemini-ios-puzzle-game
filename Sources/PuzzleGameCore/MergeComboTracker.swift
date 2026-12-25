import Foundation

public enum MergeComboTier: String, Equatable, Sendable, Codable, CaseIterable {
    case none
    case heating
    case hot
    case blazing
    case unstoppable

    public static func tier(for combo: Int) -> MergeComboTier {
        switch combo {
        case ..<2:
            return .none
        case 2...3:
            return .heating
        case 4...5:
            return .hot
        case 6...8:
            return .blazing
        default:
            return .unstoppable
        }
    }

    public var displayTitle: String {
        switch self {
        case .none:
            return "Ready"
        case .heating:
            return "Combo"
        case .hot:
            return "Hot Streak"
        case .blazing:
            return "Blazing"
        case .unstoppable:
            return "Unstoppable"
        }
    }

    public var bonusMultiplierText: String {
        switch self {
        case .none:
            return "1x"
        case .heating:
            return "1.2x"
        case .hot:
            return "1.5x"
        case .blazing:
            return "2x"
        case .unstoppable:
            return "3x"
        }
    }
}

public struct MergeComboSnapshot: Equatable, Sendable, Codable {
    public let currentCombo: Int
    public let bestCombo: Int
    public let totalMoves: Int
    public let totalMerges: Int
    public let lastScoreGained: Int

    public init(
        currentCombo: Int = 0,
        bestCombo: Int = 0,
        totalMoves: Int = 0,
        totalMerges: Int = 0,
        lastScoreGained: Int = 0
    ) {
        self.currentCombo = max(0, currentCombo)
        self.bestCombo = max(self.currentCombo, bestCombo)
        self.totalMoves = max(0, totalMoves)
        self.totalMerges = max(0, totalMerges)
        self.lastScoreGained = max(0, lastScoreGained)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let currentCombo = try container.decode(Int.self, forKey: .currentCombo)
        let bestCombo = try container.decode(Int.self, forKey: .bestCombo)
        let totalMoves = try container.decode(Int.self, forKey: .totalMoves)
        let totalMerges = try container.decode(Int.self, forKey: .totalMerges)
        let lastScoreGained = try container.decode(Int.self, forKey: .lastScoreGained)
        self.init(
            currentCombo: currentCombo,
            bestCombo: bestCombo,
            totalMoves: totalMoves,
            totalMerges: totalMerges,
            lastScoreGained: lastScoreGained
        )
    }

    public var tier: MergeComboTier {
        MergeComboTier.tier(for: currentCombo)
    }

    public var isComboActive: Bool {
        currentCombo >= 2
    }

    public var badgeText: String {
        guard isComboActive else {
            return currentCombo == 1 ? "1 merge" : "No combo"
        }
        return "\(currentCombo)x \(tier.displayTitle)"
    }

    public var summaryText: String {
        "Best \(bestCombo)x · \(totalMoves) moves · \(totalMerges) merges"
    }

    public var accessibilityDescription: String {
        if isComboActive {
            return "\(currentCombo) consecutive merges, \(tier.displayTitle), multiplier \(tier.bonusMultiplierText), best \(bestCombo)"
        }
        return "No active combo, best \(bestCombo), \(totalMoves) moves, \(totalMerges) merges"
    }
}

public struct MergeComboTracker: Equatable, Sendable {
    public private(set) var currentCombo: Int
    public private(set) var bestCombo: Int
    public private(set) var totalMoves: Int
    public private(set) var totalMerges: Int
    public private(set) var lastScoreGained: Int
    private var history: [MergeComboSnapshot]

    public init(snapshot: MergeComboSnapshot = MergeComboSnapshot()) {
        self.currentCombo = snapshot.currentCombo
        self.bestCombo = snapshot.bestCombo
        self.totalMoves = snapshot.totalMoves
        self.totalMerges = snapshot.totalMerges
        self.lastScoreGained = snapshot.lastScoreGained
        self.history = []
    }

    public var canUndo: Bool {
        !history.isEmpty
    }

    public func snapshot() -> MergeComboSnapshot {
        MergeComboSnapshot(
            currentCombo: currentCombo,
            bestCombo: bestCombo,
            totalMoves: totalMoves,
            totalMerges: totalMerges,
            lastScoreGained: lastScoreGained
        )
    }

    @discardableResult
    public mutating func record(outcome: MoveOutcome) -> MergeComboSnapshot {
        guard outcome.moved else {
            return snapshot()
        }

        history.append(snapshot())
        totalMoves += 1
        lastScoreGained = max(0, outcome.scoreGained)

        if outcome.mergedCount > 0 {
            totalMerges += outcome.mergedCount
            currentCombo += 1
            if currentCombo > bestCombo {
                bestCombo = currentCombo
            }
        } else {
            currentCombo = 0
        }

        return snapshot()
    }

    @discardableResult
    public mutating func undo() -> Bool {
        guard let previous = history.popLast() else {
            return false
        }
        currentCombo = previous.currentCombo
        bestCombo = previous.bestCombo
        totalMoves = previous.totalMoves
        totalMerges = previous.totalMerges
        lastScoreGained = previous.lastScoreGained
        return true
    }

    public mutating func reset() {
        currentCombo = 0
        bestCombo = 0
        totalMoves = 0
        totalMerges = 0
        lastScoreGained = 0
        history.removeAll()
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct MergeComboBadgeView: View {
    public let snapshot: MergeComboSnapshot
    public let palette: PuzzleThemePalette

    public init(
        snapshot: MergeComboSnapshot,
        palette: PuzzleThemePalette = .forTheme(.classic)
    ) {
        self.snapshot = snapshot
        self.palette = palette
    }

    public var statusSystemImage: String {
        switch snapshot.tier {
        case .none:
            return "circle.dashed"
        case .heating:
            return "bolt.fill"
        case .hot:
            return "flame"
        case .blazing:
            return "flame.fill"
        case .unstoppable:
            return "crown.fill"
        }
    }

    public var tierAccentColor: Color {
        switch snapshot.tier {
        case .none:
            return .secondary
        case .heating:
            return .blue
        case .hot:
            return .orange
        case .blazing:
            return .red
        case .unstoppable:
            return .purple
        }
    }

    public var borderWidth: CGFloat {
        snapshot.isComboActive ? 1.5 : 0
    }

    public var renderedBorderWidth: CGFloat {
        snapshot.isComboActive ? borderWidth : 1
    }

    public var renderedBorderColor: Color {
        snapshot.isComboActive ? tierAccentColor.opacity(0.7) : Color.secondary.opacity(0.2)
    }

    public var showsMultiplierPill: Bool {
        snapshot.isComboActive && !snapshot.tier.bonusMultiplierText.isEmpty
    }

    public var accessibilityValue: String {
        guard showsMultiplierPill else {
            return ""
        }
        return "\(snapshot.tier.displayTitle), \(snapshot.tier.bonusMultiplierText)"
    }

    public var badgeCornerRadius: CGFloat {
        10
    }

    public var badgeAccessibilityHint: String {
        snapshot.isComboActive
            ? "Current combo multiplier is active"
            : "Chain consecutive merges to increase your bonus multiplier"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Image(systemName: statusSystemImage)
                    .font(.caption.weight(.bold))
                    .foregroundColor(tierAccentColor)
                    .padding(5)
                    .background(tierAccentColor.opacity(0.14))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                Text(snapshot.badgeText)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if showsMultiplierPill {
                    Text(snapshot.tier.bonusMultiplierText)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(tierAccentColor.opacity(0.18))
                        .foregroundColor(tierAccentColor)
                        .clipShape(Capsule())
                }
            }
            Text(snapshot.summaryText)
                .font(.caption2)
                .lineLimit(2)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .foregroundColor(Color(red: palette.primaryText.red, green: palette.primaryText.green, blue: palette.primaryText.blue))
        .background(Color(red: palette.emptyTileBackground.red, green: palette.emptyTileBackground.green, blue: palette.emptyTileBackground.blue))
        .overlay(
            RoundedRectangle(cornerRadius: badgeCornerRadius)
                .strokeBorder(renderedBorderColor, lineWidth: renderedBorderWidth)
        )
        .cornerRadius(badgeCornerRadius)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(snapshot.accessibilityDescription)
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(badgeAccessibilityHint)
    }
}
#endif
