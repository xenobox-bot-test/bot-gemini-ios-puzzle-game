import Foundation

public struct DailyChallengeStatsCardContent: Equatable, Sendable {
    public let activeStreakText: String
    public let longestStreakText: String
    public let completedDaysText: String
    public let highestScoreText: String
    public let todayStatusText: String

    public init(summary: DailyChallengeBadgeSummary) {
        self.activeStreakText = "\(summary.activeStreak)d"
        self.longestStreakText = "\(summary.longestStreak)d"
        self.completedDaysText = "\(summary.totalCompletedDays)"
        self.highestScoreText = "\(summary.highestDailyScore)"
        self.todayStatusText = summary.statusText
    }

    public var accessibilityLabel: String {
        "Daily Challenge Stats, \(todayStatusText), Streak \(activeStreakText), Longest \(longestStreakText), Done \(completedDaysText), Best Score \(highestScoreText)"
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

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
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
        }
        .padding(12)
        .foregroundColor(Color(red: palette.primaryText.red, green: palette.primaryText.green, blue: palette.primaryText.blue))
        .background(Color(red: palette.emptyTileBackground.red, green: palette.emptyTileBackground.green, blue: palette.emptyTileBackground.blue))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }
}
#endif
