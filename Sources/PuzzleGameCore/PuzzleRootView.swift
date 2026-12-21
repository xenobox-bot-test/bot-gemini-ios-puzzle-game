#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleRootView: View {
    public let state: PuzzleRootState
    public let onUndo: () -> Void
    public let onReset: () -> Void
    public let onSelectSize: (BoardSizeOption) -> Void

    public init(
        state: PuzzleRootState,
        onUndo: @escaping () -> Void,
        onReset: @escaping () -> Void,
        onSelectSize: @escaping (BoardSizeOption) -> Void
    ) {
        self.state = state
        self.onUndo = onUndo
        self.onReset = onReset
        self.onSelectSize = onSelectSize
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
                onRestart: onReset
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(state.boardAccessibilityLabel))

            Text(state.statusAnnouncement)
                .font(.footnote)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}
#endif
