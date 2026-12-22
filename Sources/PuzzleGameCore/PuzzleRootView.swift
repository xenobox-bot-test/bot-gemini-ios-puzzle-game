#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleRootView: View {
    public let state: PuzzleRootState
    public let palette: PuzzleThemePalette
    public let onUndo: () -> Void
    public let onReset: () -> Void
    public let onSelectSize: (BoardSizeOption) -> Void

    public init(
        state: PuzzleRootState,
        palette: PuzzleThemePalette = .forTheme(.classic),
        onUndo: @escaping () -> Void,
        onReset: @escaping () -> Void,
        onSelectSize: @escaping (BoardSizeOption) -> Void
    ) {
        self.state = state
        self.palette = palette
        self.onUndo = onUndo
        self.onReset = onReset
        self.onSelectSize = onSelectSize
    }

    public var statusAnnouncementAccessibilityLabel: String {
        state.statusAnnouncement
    }

    public var rootAccessibilitySummary: String {
        "\(state.headerAccessibilityLabel), \(state.boardAccessibilityLabel), \(state.statusAnnouncement)"
    }

    public var boardSummaryAccessibilityLabel: String {
        let summary = state.boardSummary
        let mergeText = summary.hasMergeableMove ? "merge available" : "no merges available"
        return "\(summary.size) by \(summary.size) board, highest tile \(summary.highestTile), \(summary.occupiedCells) of \(summary.totalCells) occupied, \(summary.emptyCells) empty, \(mergeText)"
    }

    public var suggestedMoveDirection: MoveDirection? {
        state.suggestedMoveDirection
    }

    public func mergeScore(for direction: MoveDirection) -> Int {
        state.mergeScore(for: direction)
    }

    public var moveHintAccessibilityLabel: String {
        state.moveHintAccessibilityLabel
    }

    public var body: some View {
        VStack(spacing: 16) {
            PuzzleHeaderView(
                currentScore: state.currentScore,
                bestScore: state.bestScore,
                canUndo: state.canUndo,
                selectedSize: state.selectedSize,
                onUndo: onUndo,
                onReset: onReset,
                onSelectSize: onSelectSize
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(state.headerAccessibilityLabel))

            PuzzleBoardView(
                board: state.board,
                palette: palette,
                onRestart: onReset
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(state.boardAccessibilityLabel))

            Text(state.statusAnnouncement)
                .font(.footnote)
                .foregroundColor(.secondary)
                .accessibilityLabel(statusAnnouncementAccessibilityLabel)
        }
        .padding()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(rootAccessibilitySummary)
        .accessibilityValue(boardSummaryAccessibilityLabel)
        .accessibilityHint(moveHintAccessibilityLabel)
    }
}
#endif
