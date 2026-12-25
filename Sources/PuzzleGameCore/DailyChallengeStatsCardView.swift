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

    public var accessibilityHint: String {
        if todayStatusText == "Today cleared" {
            return "Today's daily challenge is complete. Return tomorrow to extend your streak"
        }
        return "Complete today's daily challenge to build your streak"
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct DailyChallengeStatsCardView: View {
    public enum VisualState: Equatable {
        case idle
        case streakActive
        case completedToday
    }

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

    public var visualState: VisualState {
        if summary.isCompletedToday {
            return .completedToday
        }
        if summary.activeStreak > 0 {
            return .streakActive
        }
        return .idle
    }

    public var accessibilityValue: String {
        content.accessibilityValue
    }

    public var accessibilityHint: String {
        switch visualState {
        case .completedToday:
            return "Today's daily challenge is complete. Return tomorrow to extend your streak"
        case .streakActive:
            return "Play today's daily challenge to keep your streak active"
        case .idle:
            return "Complete today's daily challenge to start a streak"
        }
    }

    public var statusAccentColor: Color {
        if summary.isCompletedToday {
            return .green
        }
        if summary.activeStreak > 0 {
            return .orange
        }
        return .secondary
    }

    public var cardBorderOpacity: Double {
        summary.activeStreak > 0 || summary.isCompletedToday ? 0.35 : 0.2
    }

    public var streakIconTintColor: Color {
        statusAccentColor
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: content.streakSystemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(streakIconTintColor)
                    .padding(5)
                    .background(streakIconTintColor.opacity(0.14))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                Text("Daily Challenge Stats")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                Text(content.todayStatusText)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(statusAccentColor.opacity(0.14))
                    .foregroundColor(statusAccentColor)
                    .clipShape(Capsule())
            }
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Streak")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(content.activeStreakText)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Longest")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(content.longestStreakText)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Done")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(content.completedDaysText)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Best Score")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(content.highestScoreText)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                ProgressView(value: content.streakMilestoneProgress)
                    .accentColor(statusAccentColor)
                    .accessibilityHidden(true)
                Text(content.streakMilestoneLabel)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .foregroundColor(Color(red: palette.primaryText.red, green: palette.primaryText.green, blue: palette.primaryText.blue))
        .background(Color(red: palette.emptyTileBackground.red, green: palette.emptyTileBackground.green, blue: palette.emptyTileBackground.blue))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(statusAccentColor.opacity(cardBorderOpacity), lineWidth: 1)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
