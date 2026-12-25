#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct TileCellView: View {
    public let style: TileStyle
    public let isHighestTile: Bool

    public init(
        value: Int,
        palette: PuzzleThemePalette = .forTheme(.classic),
        isHighestTile: Bool = false
    ) {
        let resolvedStyle = palette.tileStyle(for: value)
        self.style = resolvedStyle
        self.isHighestTile = !resolvedStyle.isEmpty && isHighestTile
    }

    public var isMilestoneTile: Bool {
        !style.isEmpty && style.value >= 2048
    }

    public var isHighlighted: Bool {
        isHighestTile || isMilestoneTile
    }

    public var borderWidth: CGFloat {
        if isMilestoneTile {
            return 3
        }
        if isHighestTile {
            return 2
        }
        return 0
    }

    public var borderColor: Color {
        if isMilestoneTile {
            return Color.yellow
        }
        if isHighestTile {
            return Color.accentColor
        }
        return Color.clear
    }

    public var accessibilityLabel: String {
        style.isEmpty ? "Empty tile" : "Tile \(style.displayText)"
    }

    public var accessibilityValue: String {
        if isMilestoneTile && isHighestTile {
            return "Highest milestone tile"
        }
        if isMilestoneTile {
            return "Milestone tile"
        }
        if isHighestTile {
            return "Highest tile"
        }
        return ""
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(red: style.background.red, green: style.background.green, blue: style.background.blue))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(borderColor, lineWidth: borderWidth)
                )
            if !style.isEmpty {
                Text(style.displayText)
                    .font(.system(size: fontSize, weight: .bold))
                    .foregroundColor(Color(red: style.foreground.red, green: style.foreground.green, blue: style.foreground.blue))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .shadow(
            color: isMilestoneTile ? Color.yellow.opacity(0.35) : (isHighestTile ? Color.black.opacity(0.16) : Color.clear),
            radius: isHighlighted ? 4 : 0,
            x: 0,
            y: isHighlighted ? 2 : 0
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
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

    public var accessibilityLabel: String {
        switch state {
        case .hidden:
            return ""
        case .won(let finalScore):
            return "You win, Score: \(finalScore)"
        case .gameOver(let finalScore):
            return "Game over, Score: \(finalScore)"
        }
    }

    public var restartButtonAccessibilityLabel: String {
        "Start new game"
    }

    public var restartButtonAccessibilityHint: String {
        "Dismisses the overlay and starts a fresh game"
    }

    public var statusSystemImage: String {
        switch state {
        case .hidden:
            return ""
        case .won:
            return "trophy.fill"
        case .gameOver:
            return "xmark.octagon.fill"
        }
    }

    public var statusAccentColor: Color {
        switch state {
        case .hidden:
            return .secondary
        case .won:
            return .orange
        case .gameOver:
            return .red
        }
    }

    public var formattedScoreText: String {
        switch state {
        case .hidden:
            return ""
        case .won(let finalScore), .gameOver(let finalScore):
            return "Score: \(Self.formatGroupedScore(finalScore))"
        }
    }

    public static func formatGroupedScore(_ score: Int) -> String {
        let clamped = max(0, score)
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.groupingSeparator = ","
        formatter.usesGroupingSeparator = true
        formatter.groupingSize = 3
        return formatter.string(from: NSNumber(value: clamped)) ?? "\(clamped)"
    }

    public var body: some View {
        switch state {
        case .hidden:
            EmptyView()
        case .won:
            overlayCard(title: "You Win!")
        case .gameOver:
            overlayCard(title: "Game Over")
        }
    }

    private func overlayCard(title: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: statusSystemImage)
                .font(.system(size: 36))
                .foregroundColor(statusAccentColor)
            Text(title)
                .font(.title2)
                .fontWeight(.bold)
            Text(formattedScoreText)
                .font(.headline)
            Button("New Game", action: onRestart)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(8)
                .accessibilityLabel(restartButtonAccessibilityLabel)
                .accessibilityHint(restartButtonAccessibilityHint)
        }
        .padding(24)
        .background(Color.white.opacity(0.92))
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleBoardView: View {
    public let board: GameBoard
    public let palette: PuzzleThemePalette
    public let onRestart: () -> Void

    public init(
        board: GameBoard,
        palette: PuzzleThemePalette = .forTheme(.classic),
        onRestart: @escaping () -> Void
    ) {
        self.board = board
        self.palette = palette
        self.onRestart = onRestart
    }

    public var highestTileValue: Int {
        max(0, board.cells.flatMap { $0 }.max() ?? 0)
    }

    public func isHighestTile(row: Int, column: Int) -> Bool {
        guard row >= 0,
              row < board.cells.count,
              column >= 0,
              column < board.cells[row].count else {
            return false
        }
        let highest = highestTileValue
        let value = board.cells[row][column]
        return highest > 0 && value == highest
    }

    public var accessibilityLabel: String {
        "Game board, \(board.size) by \(board.size)"
    }

    public var body: some View {
        ZStack {
            VStack(spacing: 8) {
                ForEach(0..<board.size, id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(0..<board.size, id: \.self) { column in
                            TileCellView(
                                value: board.cells[row][column],
                                palette: palette,
                                isHighestTile: isHighestTile(row: row, column: column)
                            )
                        }
                    }
                }
            }
            .padding(8)
            .background(
                Color(
                    red: palette.boardBackground.red,
                    green: palette.boardBackground.green,
                    blue: palette.boardBackground.blue
                )
            )
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.black.opacity(0.12), lineWidth: 1)
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel(accessibilityLabel)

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
