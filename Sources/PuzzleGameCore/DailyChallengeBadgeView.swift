import Foundation

public struct DailyChallengeBadgeSummary: Equatable, Sendable {
    public let activeStreak: Int
    public let longestStreak: Int
    public let totalCompletedDays: Int
    public let highestDailyScore: Int
    public let isCompletedToday: Bool

    public init(
        activeStreak: Int,
        longestStreak: Int,
        totalCompletedDays: Int,
        highestDailyScore: Int,
        isCompletedToday: Bool
    ) {
        let normalizedActive = max(0, activeStreak)
        let normalizedLongest = max(normalizedActive, max(0, longestStreak))
        let normalizedTotal = max(normalizedLongest, max(0, totalCompletedDays))
        self.activeStreak = normalizedActive
        self.longestStreak = normalizedLongest
        self.totalCompletedDays = normalizedTotal
        self.highestDailyScore = normalizedTotal > 0 ? max(0, highestDailyScore) : 0
        self.isCompletedToday = isCompletedToday && normalizedTotal > 0
    }

    public var badgeText: String {
        activeStreak > 0 ? "\(activeStreak)d streak" : "No streak"
    }

    public var detailText: String {
        "Best \(longestStreak)d · \(totalCompletedDays) done"
    }

    public var statusText: String {
        isCompletedToday ? "Today cleared" : "Today open"
    }

    public var accessibilityLabel: String {
        "\(badgeText), \(statusText), \(detailText)"
    }

    public static func from(stats: DailyChallengeStats, asOf seed: DailyChallengeSeed) -> DailyChallengeBadgeSummary {
        DailyChallengeBadgeSummary(
            activeStreak: stats.activeStreak(asOf: seed),
            longestStreak: stats.longestStreak,
            totalCompletedDays: stats.totalCompletedDays,
            highestDailyScore: stats.highestDailyScore,
            isCompletedToday: stats.isCompleted(for: seed)
        )
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct DailyChallengeBadgeView: View {
    public let summary: DailyChallengeBadgeSummary
    public let palette: PuzzleThemePalette

    public init(
        summary: DailyChallengeBadgeSummary,
        palette: PuzzleThemePalette = .forTheme(.classic)
    ) {
        self.summary = summary
        self.palette = palette
    }

    public var accessibilityLabel: String {
        summary.accessibilityLabel
    }

    public var statusSystemImageName: String {
        summary.isCompletedToday ? "checkmark.circle.fill" : "circle"
    }

    public var isStreakAtRisk: Bool {
        summary.activeStreak > 0 && !summary.isCompletedToday
    }

    public var statusTintColor: Color {
        if summary.isCompletedToday {
            return .green
        }
        if isStreakAtRisk {
            return .orange
        }
        return .secondary
    }

    public var statusBorderOpacity: Double {
        if summary.isCompletedToday {
            return 0.5
        }
        if isStreakAtRisk {
            return 0.65
        }
        return 0.0
    }

    public var iconChipBackgroundColor: Color {
        statusTintColor.opacity(0.14)
    }

    public var statusPillBackgroundColor: Color {
        statusTintColor.opacity(0.14)
    }

    public var statusAccessibilityHint: String {
        if summary.isCompletedToday {
            return "Today's daily challenge is already cleared"
        }
        if isStreakAtRisk {
            return "Complete today's daily challenge to keep your streak alive"
        }
        return "Play today's daily challenge to start a streak"
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: statusSystemImageName)
                .font(.caption.weight(.semibold))
                .foregroundColor(statusTintColor)
                .padding(5)
                .background(iconChipBackgroundColor)
                .clipShape(Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(summary.badgeText)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(summary.statusText)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(statusPillBackgroundColor)
                        .foregroundColor(statusTintColor)
                        .clipShape(Capsule())
                }
                if summary.totalCompletedDays > 0 {
                    Text(summary.detailText)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .foregroundColor(Color(red: palette.primaryText.red, green: palette.primaryText.green, blue: palette.primaryText.blue))
        .background(Color(red: palette.emptyTileBackground.red, green: palette.emptyTileBackground.green, blue: palette.emptyTileBackground.blue))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(statusTintColor.opacity(statusBorderOpacity), lineWidth: 1)
        )
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(statusAccessibilityHint)
    }
}
#endif
