import Foundation

public enum GameResultOutcome: String, Equatable, Sendable, Codable {
    case won
    case gameOver
    case inProgress

    public static func from(status: GameStatus) -> GameResultOutcome {
        switch status {
        case .won:
            return .won
        case .lost:
            return .gameOver
        case .playing:
            return .inProgress
        }
    }
}

public struct GameResultSummary: Equatable, Sendable, Codable {
    public let outcome: GameResultOutcome
    public let score: Int
    public let bestScore: Int
    public let highestTile: Int
    public let boardSizeLabel: String
    public let bestCombo: Int
    public let totalMoves: Int
    public let totalMerges: Int
    public let dailyDateIdentifier: String?

    public init(
        outcome: GameResultOutcome,
        score: Int,
        bestScore: Int,
        highestTile: Int,
        boardSizeLabel: String,
        bestCombo: Int,
        totalMoves: Int,
        totalMerges: Int,
        dailyDateIdentifier: String? = nil
    ) {
        self.outcome = outcome
        self.score = max(0, score)
        self.bestScore = max(self.score, bestScore)
        self.highestTile = max(0, highestTile)
        self.boardSizeLabel = boardSizeLabel
        self.bestCombo = max(0, bestCombo)
        self.totalMoves = max(0, totalMoves)
        self.totalMerges = max(0, totalMerges)
        self.dailyDateIdentifier = dailyDateIdentifier?.isEmpty == true ? nil : dailyDateIdentifier
    }

    public var isNewBestScore: Bool {
        score > 0 && score == bestScore
    }

    public var title: String {
        switch outcome {
        case .won:
            return dailyDateIdentifier != nil ? "Daily Complete!" : "You Won!"
        case .gameOver:
            return dailyDateIdentifier != nil ? "Daily Over" : "Game Over"
        case .inProgress:
            return dailyDateIdentifier != nil ? "Daily In Progress" : "In Progress"
        }
    }

    public var headlineStatsText: String {
        "Score \(score) · Best \(bestScore) · Max Tile \(highestTile)"
    }

    public var comboStatsText: String {
        "Best Combo \(bestCombo)x · \(totalMoves) moves · \(totalMerges) merges"
    }

    public var mergeRatePercentage: Int {
        guard totalMoves > 0 else {
            return 0
        }
        return min(100, Int((Double(totalMerges) / Double(totalMoves) * 100.0).rounded()))
    }

    public var averageScorePerMove: Int {
        guard totalMoves > 0 else {
            return 0
        }
        return Int((Double(score) / Double(totalMoves)).rounded())
    }

    public var efficiencyStatsText: String? {
        guard totalMoves > 0 else {
            return nil
        }
        return "Merge Rate \(mergeRatePercentage)% · \(averageScorePerMove) pts/move"
    }

    public var shareText: String {
        let modeHeader: String
        if let dailyDateIdentifier {
            modeHeader = "Puzzle Game Daily (\(dailyDateIdentifier)) · \(boardSizeLabel)"
        } else {
            modeHeader = "Puzzle Game · \(boardSizeLabel)"
        }

        let outcomeLine: String
        switch outcome {
        case .won:
            outcomeLine = "Result: Victory"
        case .gameOver:
            outcomeLine = "Result: Game Over"
        case .inProgress:
            outcomeLine = "Result: In Progress"
        }

        var lines = [
            modeHeader,
            outcomeLine,
            "Score: \(score) (Best: \(bestScore))",
            "Max Tile: \(highestTile)",
            "Best Combo: \(bestCombo)x",
            "Moves: \(totalMoves) · Merges: \(totalMerges)"
        ]
        if let efficiencyStatsText {
            lines.append(efficiencyStatsText)
        }
        if isNewBestScore {
            lines.append("New Best Score!")
        }
        return lines.joined(separator: "\n")
    }

    public var accessibilitySummary: String {
        var parts = [
            title,
            boardSizeLabel,
            "Score \(score)",
            "Best \(bestScore)",
            "Highest tile \(highestTile)",
            "Best combo \(bestCombo)x",
            "\(totalMoves) moves",
            "\(totalMerges) merges"
        ]
        if let dailyDateIdentifier {
            parts.insert("Daily \(dailyDateIdentifier)", at: 1)
        }
        if totalMoves > 0 {
            let pointUnit = averageScorePerMove == 1 ? "point" : "points"
            parts.append("merge rate \(mergeRatePercentage)%")
            parts.append("\(averageScorePerMove) \(pointUnit) per move")
        }
        if isNewBestScore {
            parts.append("New best score")
        }
        return parts.joined(separator: ", ")
    }

    public static func from(
        state: PuzzleRootState,
        dailyDateIdentifier: String? = nil
    ) -> GameResultSummary {
        GameResultSummary(
            outcome: GameResultOutcome.from(status: state.boardStatus),
            score: state.currentScore,
            bestScore: state.bestScore,
            highestTile: state.boardHighestTile,
            boardSizeLabel: state.selectedSize.label,
            bestCombo: state.comboSnapshot.bestCombo,
            totalMoves: state.comboSnapshot.totalMoves,
            totalMerges: state.comboSnapshot.totalMerges,
            dailyDateIdentifier: dailyDateIdentifier
        )
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct GameResultSummaryCardView: View {
    public enum VisualState: Equatable {
        case victory
        case newBest
        case gameOver
        case inProgress
    }

    public let summary: GameResultSummary
    public let palette: PuzzleThemePalette
    public let onShare: (() -> Void)?
    public let onContinueEndless: (() -> Void)?

    public init(
        summary: GameResultSummary,
        palette: PuzzleThemePalette = .forTheme(.classic),
        onContinueEndless: (() -> Void)? = nil,
        onShare: (() -> Void)? = nil
    ) {
        self.summary = summary
        self.palette = palette
        self.onContinueEndless = onContinueEndless
        self.onShare = onShare
    }

    public var outcomeSystemImage: String {
        switch summary.outcome {
        case .won:
            return "trophy.fill"
        case .gameOver:
            return "flag.checkered"
        case .inProgress:
            return "play.circle.fill"
        }
    }

    public var outcomeAccentColor: Color {
        switch summary.outcome {
        case .won:
            return .orange
        case .gameOver:
            return .red
        case .inProgress:
            return .blue
        }
    }

    public var mergeRateProgress: Double {
        max(0.0, min(1.0, Double(summary.mergeRatePercentage) / 100.0))
    }

    public var outcomeBadgeText: String {
        switch summary.outcome {
        case .won:
            return "Victory"
        case .gameOver:
            return "Game Over"
        case .inProgress:
            return "In Progress"
        }
    }

    public var cardBorderColor: Color {
        summary.isNewBestScore ? Color.orange.opacity(0.6) : outcomeAccentColor.opacity(0.25)
    }

    public var visualState: VisualState {
        if summary.isNewBestScore {
            return .newBest
        }
        switch summary.outcome {
        case .won:
            return .victory
        case .gameOver:
            return .gameOver
        case .inProgress:
            return .inProgress
        }
    }

    public var accessibilityHint: String {
        if onContinueEndless != nil && onShare != nil {
            return "Use Continue Playing for endless mode or Share Result to copy your summary"
        }
        if onContinueEndless != nil {
            return "Use Continue Playing to keep playing in endless mode"
        }
        if onShare != nil {
            return "Use Share Result to copy your game summary"
        }
        switch visualState {
        case .newBest:
            return "New best score achieved"
        case .victory:
            return "You reached the target tile"
        case .gameOver:
            return "Start a new game to try again"
        case .inProgress:
            return "Game currently in progress"
        }
    }

    public var cardBorderWidth: CGFloat {
        summary.isNewBestScore ? 1.5 : 1.0
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: outcomeSystemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(outcomeAccentColor)
                    .padding(5)
                    .background(outcomeAccentColor.opacity(0.14))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                Text(summary.title)
                    .font(.headline)
                Spacer(minLength: 4)
                if summary.isNewBestScore {
                    Text("NEW BEST")
                        .font(.caption2.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.orange.opacity(0.22))
                        .foregroundColor(.orange)
                        .clipShape(Capsule())
                } else {
                    Text(outcomeBadgeText)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(outcomeAccentColor.opacity(0.14))
                        .foregroundColor(outcomeAccentColor)
                        .clipShape(Capsule())
                        .accessibilityHidden(true)
                }
            }

            if let dailyDate = summary.dailyDateIdentifier {
                Text("Daily \(dailyDate) · \(summary.boardSizeLabel)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text(summary.boardSizeLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text(summary.headlineStatsText)
                .font(.subheadline.weight(.medium))

            Text(summary.comboStatsText)
                .font(.caption)
                .foregroundColor(.secondary)

            if let efficiencyStatsText = summary.efficiencyStatsText {
                VStack(alignment: .leading, spacing: 4) {
                    Text(efficiencyStatsText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    ProgressView(value: mergeRateProgress)
                        .accentColor(outcomeAccentColor)
                        .accessibilityHidden(true)
                }
            }

            if onShare != nil || onContinueEndless != nil {
                HStack(spacing: 8) {
                    if let onContinueEndless {
                        Button("Continue Playing") {
                            onContinueEndless()
                        }
                        .buttonStyle(PlainButtonStyle())
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(outcomeAccentColor.opacity(0.16))
                        .foregroundColor(outcomeAccentColor)
                        .clipShape(Capsule())
                        .accessibilityLabel("Continue playing in endless mode")
                    }
                    if let onShare {
                        Button("Share Result") {
                            onShare()
                        }
                        .buttonStyle(PlainButtonStyle())
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.secondary.opacity(0.14))
                        .foregroundColor(.primary)
                        .clipShape(Capsule())
                        .accessibilityLabel("Share game result")
                    }
                }
            }
        }
        .padding(12)
        .foregroundColor(Color(red: palette.primaryText.red, green: palette.primaryText.green, blue: palette.primaryText.blue))
        .background(Color(red: palette.emptyTileBackground.red, green: palette.emptyTileBackground.green, blue: palette.emptyTileBackground.blue))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(cardBorderColor, lineWidth: cardBorderWidth)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(summary.accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
