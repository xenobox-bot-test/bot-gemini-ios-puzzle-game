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

    public var body: some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            Text(displayValue)
                .font(.title3)
                .fontWeight(.bold)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isHighlighted ? Color.orange.opacity(0.22) : Color.secondary.opacity(0.12))
        .cornerRadius(8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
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

    public init(
        currentScore: Int,
        bestScore: Int,
        canUndo: Bool,
        selectedSize: BoardSizeOption,
        onUndo: @escaping () -> Void,
        onReset: @escaping () -> Void,
        onSelectSize: @escaping (BoardSizeOption) -> Void
    ) {
        self.currentScore = currentScore
        self.bestScore = bestScore
        self.canUndo = canUndo
        self.selectedSize = selectedSize
        self.onUndo = onUndo
        self.onReset = onReset
        self.onSelectSize = onSelectSize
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

    public var headerAccessibilitySummary: String {
        "Score: \(currentScore), Best: \(bestScore), Board size: \(selectedSize.label)"
    }

    public var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ScoreBadgeView(title: "SCORE", value: currentScore)
                ScoreBadgeView(title: "BEST", value: bestScore, isHighlighted: isNewBestScore)
                Spacer()
                Button("Undo", action: onUndo)
                    .disabled(!canUndo)
                    .accessibilityLabel(undoButtonAccessibilityLabel)
                    .accessibilityHint(undoButtonAccessibilityHint)
                Button("New Game", action: onReset)
                    .accessibilityLabel(resetButtonAccessibilityLabel)
                    .accessibilityHint(resetButtonAccessibilityHint)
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
