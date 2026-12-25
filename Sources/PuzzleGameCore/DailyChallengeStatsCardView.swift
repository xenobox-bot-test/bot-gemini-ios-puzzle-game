import Foundation

public struct DailyChallengeStatsCardContent: Equatable, Sendable {
    public let activeStreakText: String
    public let longestStreakText: String
    public let completedDaysText: String
    public let highestScoreText: String
    public let todayStatusText: String
    public let streakMilestoneTarget: Int
    public let streakMilestoneProgress: Double
    public let streakMilestoneLabel: String
    public let streakSystemImage: String

    public init(summary: DailyChallengeBadgeSummary) {
        let clampedStreak = max(0, summary.activeStreak)
        let target = Self.nextStreakMilestone(for: clampedStreak)
        self.activeStreakText = "\(summary.activeStreak)d"
        self.longestStreakText = "\(summary.longestStreak)d"
        self.completedDaysText = "\(summary.totalCompletedDays)"
        self.highestScoreText = "\(summary.highestDailyScore)"
        self.todayStatusText = summary.statusText
        self.streakMilestoneTarget = target
        self.streakMilestoneProgress = min(1.0, Double(clampedStreak) / Double(target))
        self.streakMilestoneLabel = "\(clampedStreak) / \(target)d to next streak badge"
        self.streakSystemImage = clampedStreak > 0 ? "flame.fill" : "calendar"
    }

    public static func nextStreakMilestone(for streak: Int) -> Int {
        let clamped = max(0, streak)
        let milestones = [3, 7, 14, 30, 60, 100]
        if let next = milestones.first(where: { clamped < $0 }) {
            return next
        }
        let maxHundredBucket = Int.max / 100
        let currentBucket = clamped / 100
        if currentBucket >= maxHundredBucket {
            return Int.max
        }
        return (currentBucket + 1) * 100
    }

    public var accessibilityLabel: String {
        "Daily Challenge Stats, \(todayStatusText), Streak \(activeStreakText), Longest \(longestStreakText), Done \(completedDaysText), Best Score \(highestScoreText)"
    }

    public var accessibilityValue: String {
        streakMilestoneLabel
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct DailyChallengeStatsCardView: View {
    public let summary: DailyChallengeBadgeSummary
    public let content: DailyChallengeStatsCardContent
    public let palette: PuzzleThemePalette

    public init(
        summary: DailyChallengeBadgeSummary,
        palette: PuzzleThemePalette = .forTheme(.classic)
    ) {
        self.summary = summary
        self.content = DailyChallengeStatsCardContent(summary: summary)
        self.palette = palette
    }

    public var accessibilityLabel: String {
        content.accessibilityLabel
    }

    public var accessibilityValue: String {
        content.accessibilityValue
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: content.streakSystemImage)
                    .foregroundColor(summary.activeStreak > 0 ? .orange : .secondary)
                Text("Daily Challenge Stats")
                    .font(.headline)
                Spacer()
                Text(content.todayStatusText)
                    .font(.caption)
            }
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Streak")
                        .font(.caption2)
                    Text(content.activeStreakText)
                        .font(.subheadline.weight(.semibold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Longest")
                        .font(.caption2)
                    Text(content.longestStreakText)
                        .font(.subheadline.weight(.semibold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Done")
                        .font(.caption2)
                    Text(content.completedDaysText)
                        .font(.subheadline.weight(.semibold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Best Score")
                        .font(.caption2)
                    Text(content.highestScoreText)
                        .font(.subheadline.weight(.semibold))
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                ProgressView(value: content.streakMilestoneProgress)
                Text(content.streakMilestoneLabel)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .foregroundColor(Color(red: palette.primaryText.red, green: palette.primaryText.green, blue: palette.primaryText.blue))
        .background(Color(red: palette.emptyTileBackground.red, green: palette.emptyTileBackground.green, blue: palette.emptyTileBackground.blue))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
    }
}
#endif
