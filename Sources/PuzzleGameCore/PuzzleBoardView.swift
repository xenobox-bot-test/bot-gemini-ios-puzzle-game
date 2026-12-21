#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct TileCellView: View {
    public let style: TileStyle

    public init(value: Int) {
        self.style = TileStyle.forValue(value)
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(red: style.background.red, green: style.background.green, blue: style.background.blue))
            if !style.isEmpty {
                Text(style.displayText)
                    .font(.system(size: fontSize, weight: .bold))
                    .foregroundColor(Color(red: style.foreground.red, green: style.foreground.green, blue: style.foreground.blue))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private var fontSize: CGFloat {
        switch style.fontScale {
        case .regular:
            return 28
        case .compact:
            return 22
        case .condensed:
            return 18
        case .micro:
            return 14
        }
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct GameOverlayView: View {
    public let state: GameOverlayState
    public let onRestart: () -> Void

    public init(state: GameOverlayState, onRestart: @escaping () -> Void) {
        self.state = state
        self.onRestart = onRestart
    }

    public var body: some View {
        switch state {
        case .hidden:
            EmptyView()
        case .won(let finalScore):
            overlayCard(title: "You Win!", score: finalScore)
        case .gameOver(let finalScore):
            overlayCard(title: "Game Over", score: finalScore)
        }
    }

    private func overlayCard(title: String, score: Int) -> some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.title2)
                .fontWeight(.bold)
            Text("Score: \(score)")
                .font(.headline)
            Button("New Game", action: onRestart)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(8)
        }
        .padding(24)
        .background(Color.white.opacity(0.92))
        .cornerRadius(12)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleBoardView: View {
    public let board: GameBoard
    public let onRestart: () -> Void

    public init(board: GameBoard, onRestart: @escaping () -> Void) {
        self.board = board
        self.onRestart = onRestart
    }

    public var body: some View {
        ZStack {
            VStack(spacing: 8) {
                ForEach(0..<board.size, id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(0..<board.size, id: \.self) { column in
                            TileCellView(value: board.cells[row][column])
                        }
                    }
                }
            }
            .padding(8)
            .background(Color(red: 0.73, green: 0.68, blue: 0.63))
            .cornerRadius(12)

            let overlayState = GameOverlayState.from(board: board)
            if overlayState != .hidden {
                Color.black.opacity(0.25)
                    .cornerRadius(12)
                GameOverlayView(state: overlayState, onRestart: onRestart)
            }
        }
    }
}
#endif
