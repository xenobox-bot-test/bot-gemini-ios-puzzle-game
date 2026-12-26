#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct ScoreBadgeView: View {
    public let title: String
    public let value: Int
    public let isHighlighted: Bool

    public init(title: String, value: Int, isHighlighted: Bool = false) {
        self.title = title
        self.value = value
        self.isHighlighted = isHighlighted
    }

    public var displayValue: String {
        Self.formatGroupedScore(value)
    }

    public static func formatGroupedScore(_ value: Int) -> String {
        let clamped = max(0, value)
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.groupingSeparator = ","
        formatter.usesGroupingSeparator = true
        formatter.groupingSize = 3
        return formatter.string(from: NSNumber(value: clamped)) ?? "\(clamped)"
    }

    public var accessibilityLabel: String {
        "\(title): \(value)"
    }

    public var borderWidth: CGFloat {
        isHighlighted ? 1.5 : 0
    }

    public var badgeCornerRadius: CGFloat {
        10
    }

    public var badgeAccessibilityHint: String {
        isHighlighted ? "Current personal best score" : "Current game score"
    }

    public var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                if isHighlighted {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundColor(.orange)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(isHighlighted ? .orange : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Text(displayValue)
                .font(.title3.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isHighlighted ? Color.orange.opacity(0.22) : Color.secondary.opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: badgeCornerRadius)
                .strokeBorder(isHighlighted ? Color.orange.opacity(0.75) : Color.secondary.opacity(0.2), lineWidth: isHighlighted ? borderWidth : 1)
        )
        .cornerRadius(badgeCornerRadius)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(badgeAccessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleHeaderView: View {
    public let currentScore: Int
    public let bestScore: Int
    public let canUndo: Bool
    public let selectedSize: BoardSizeOption
    public let onUndo: () -> Void
    public let onReset: () -> Void
    public let onSelectSize: (BoardSizeOption) -> Void
    public let isScoreHidden: Bool

    public init(
        currentScore: Int,
        bestScore: Int,
        canUndo: Bool,
        selectedSize: BoardSizeOption,
        onUndo: @escaping () -> Void,
        onReset: @escaping () -> Void,
        onSelectSize: @escaping (BoardSizeOption) -> Void,
        isScoreHidden: Bool = false
    ) {
        self.currentScore = currentScore
        self.bestScore = bestScore
        self.canUndo = canUndo
        self.selectedSize = selectedSize
        self.onUndo = onUndo
        self.onReset = onReset
        self.onSelectSize = onSelectSize
        self.isScoreHidden = isScoreHidden
    }

    public var undoButtonAccessibilityLabel: String {
        canUndo ? "Undo last move" : "Undo unavailable"
    }

    public var resetButtonAccessibilityLabel: String {
        "Start new game"
    }

    public var sizePickerAccessibilityLabel: String {
        "Board size: \(selectedSize.label)"
    }

    public var undoButtonAccessibilityHint: String {
        canUndo ? "Reverts the board to the previous move" : "Make a move to enable undo"
    }

    public var resetButtonAccessibilityHint: String {
        "Starts a fresh game on the current board size"
    }

    public var sizePickerAccessibilityHint: String {
        "Changes the board grid dimensions and starts a new game"
    }

    public var isNewBestScore: Bool {
        currentScore > 0 && bestScore > 0 && currentScore >= bestScore
    }

    public var shouldShowBestProgress: Bool {
        !isScoreHidden && bestScore > 0
    }

    public var bestScoreProgress: Double {
        guard bestScore > 0 else { return 0 }
        let clampedCurrent = max(0, currentScore)
        return min(1.0, Double(clampedCurrent) / Double(bestScore))
    }

    public var pointsRemainingToBest: Int {
        guard bestScore > 0 else { return 0 }
        return max(0, bestScore - max(0, currentScore))
    }

    public var bestScoreProgressLabel: String {
        if isNewBestScore {
            return "New Best!"
        }
        if bestScore <= 0 {
            return ""
        }
        let remaining = ScoreBadgeView.formatGroupedScore(pointsRemainingToBest)
        return "\(remaining) to best"
    }

    public var bestScoreProgressAccessibilityValue: String {
        guard bestScore > 0 else { return "" }
        let percent = Int((bestScoreProgress * 100.0).rounded())
        return isNewBestScore ? "New Best, 100%" : "\(percent)% of best score"
    }

    public var headerAccessibilitySummary: String {
        if isScoreHidden {
            return "Score hidden in focus mode, Board size: \(selectedSize.label)"
        }
        return "Score: \(currentScore), Best: \(bestScore), Board size: \(selectedSize.label)"
    }

    public var bestScorePercentageText: String {
        guard bestScore > 0 else { return "0%" }
        let percent = Int((bestScoreProgress * 100.0).rounded())
        return "\(percent)%"
    }

    public var bestScoreProgressSystemImage: String {
        isNewBestScore ? "star.fill" : "flag.fill"
    }

    public var bestScoreAccentColor: Color {
        isNewBestScore ? .orange : .accentColor
    }

    public var undoButtonBackgroundColor: Color {
        canUndo ? Color.secondary.opacity(0.16) : Color.secondary.opacity(0.08)
    }

    public var undoButtonForegroundColor: Color {
        canUndo ? .primary : .secondary
    }

    public var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                if isScoreHidden {
                    Label("Score hidden", systemImage: "eye.slash")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.secondary.opacity(0.12))
                        .cornerRadius(8)
                        .accessibilityLabel(Text("Score hidden in focus mode"))
                } else {
                    ScoreBadgeView(title: "SCORE", value: currentScore)
                    ScoreBadgeView(title: "BEST", value: bestScore, isHighlighted: isNewBestScore)
                }
                Spacer(minLength: 4)
                Button(action: onUndo) {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(undoButtonBackgroundColor)
                        .foregroundColor(undoButtonForegroundColor)
                        .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(!canUndo)
                .accessibilityLabel(undoButtonAccessibilityLabel)
                .accessibilityHint(undoButtonAccessibilityHint)
                Button(action: onReset) {
                    Label("New Game", systemImage: "arrow.counterclockwise")
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.accentColor.opacity(0.16))
                        .foregroundColor(.accentColor)
                        .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel(resetButtonAccessibilityLabel)
                .accessibilityHint(resetButtonAccessibilityHint)
            }

            if shouldShowBestProgress {
                VStack(spacing: 5) {
                    HStack(spacing: 6) {
                        Image(systemName: bestScoreProgressSystemImage)
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(isNewBestScore ? .orange : .secondary)
                            .accessibilityHidden(true)
                        Text(bestScoreProgressLabel)
                            .font(.caption)
                            .fontWeight(isNewBestScore ? .semibold : .regular)
                            .foregroundColor(isNewBestScore ? .orange : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        Text(bestScorePercentageText)
                            .font(.caption2.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(bestScoreAccentColor.opacity(0.14))
                            .foregroundColor(isNewBestScore ? .orange : .secondary)
                            .clipShape(Capsule())
                    }
                    ProgressView(value: bestScoreProgress, total: 1.0)
                        .accentColor(bestScoreAccentColor)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.secondary.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(bestScoreAccentColor.opacity(isNewBestScore ? 0.35 : 0.16), lineWidth: 1)
                )
                .cornerRadius(10)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Best score progress")
                .accessibilityValue(bestScoreProgressAccessibilityValue)
            }

            Picker(
                "Board Size",
                selection: Binding(
                    get: { selectedSize },
                    set: { onSelectSize($0) }
                )
            ) {
                ForEach(BoardSizeOption.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .accessibilityLabel(sizePickerAccessibilityLabel)
            .accessibilityHint(sizePickerAccessibilityHint)
        }
        .padding()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(headerAccessibilitySummary)
    }
}
#endif
