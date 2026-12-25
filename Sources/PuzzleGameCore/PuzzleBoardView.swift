#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct TileCellView: View {
    public let style: TileStyle
    public let isHighestTile: Bool

    public init(
        value: Int,
        palette: PuzzleThemePalette = .forTheme(.classic),
        accessibilityMode: TilePaletteMode = .standard,
        contrastPreference: TileLabelContrastPreference? = nil,
        isHighestTile: Bool = false
    ) {
        let baseStyle = palette.tileStyle(for: value, accessibilityMode: accessibilityMode)
        let resolvedStyle: TileStyle
        if let contrastPreference {
            let adjustedForeground = TileLabelContrastAdvisor.resolvedForeground(
                for: baseStyle,
                preference: contrastPreference
            )
            resolvedStyle = TileStyle(
                value: baseStyle.value,
                displayText: baseStyle.displayText,
                background: baseStyle.background,
                foreground: adjustedForeground,
                fontScale: baseStyle.fontScale,
                isEmpty: baseStyle.isEmpty
            )
        } else {
            resolvedStyle = baseStyle
        }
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

    public var statusBadgeText: String {
        switch state {
        case .hidden:
            return ""
        case .won:
            return "Victory"
        case .gameOver:
            return "Game Over"
        }
    }

    public var overlayBorderColor: Color {
        statusAccentColor.opacity(0.35)
    }

    private func overlayCard(title: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: statusSystemImage)
                .font(.system(size: 32, weight: .semibold))
                .foregroundColor(statusAccentColor)
                .padding(14)
                .background(statusAccentColor.opacity(0.14))
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(statusBadgeText)
                .font(.caption2.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(statusAccentColor.opacity(0.14))
                .foregroundColor(statusAccentColor)
                .clipShape(Capsule())
                .accessibilityHidden(true)
            Text(title)
                .font(.title2.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Text(formattedScoreText)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Button("New Game", action: onRestart)
                .buttonStyle(PlainButtonStyle())
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .clipShape(Capsule())
                .accessibilityLabel(restartButtonAccessibilityLabel)
                .accessibilityHint(restartButtonAccessibilityHint)
        }
        .padding(24)
        .background(Color.white.opacity(0.94))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(overlayBorderColor, lineWidth: 1.5)
        )
        .cornerRadius(16)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleBoardView: View {
    public let board: GameBoard
    public let palette: PuzzleThemePalette
    public let accessibilityMode: TilePaletteMode
    public let contrastPreference: TileLabelContrastPreference?
    public let swipeSensitivitySnapshot: SwipeSensitivitySnapshot?
    public let onRestart: () -> Void

    public init(
        board: GameBoard,
        palette: PuzzleThemePalette = .forTheme(.classic),
        accessibilityMode: TilePaletteMode = .standard,
        contrastPreference: TileLabelContrastPreference? = nil,
        swipeSensitivitySnapshot: SwipeSensitivitySnapshot? = nil,
        onRestart: @escaping () -> Void
    ) {
        self.board = board
        self.palette = palette
        self.accessibilityMode = accessibilityMode
        self.contrastPreference = contrastPreference
        self.swipeSensitivitySnapshot = swipeSensitivitySnapshot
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

    public var measuredMinimumContrastRatio: Double? {
        var minimum: Double?
        for row in board.cells {
            for value in row where value > 0 {
                let baseStyle = palette.tileStyle(for: value, accessibilityMode: accessibilityMode)
                let foreground: TileColorRGB
                if let contrastPreference {
                    foreground = TileLabelContrastAdvisor.resolvedForeground(
                        for: baseStyle,
                        preference: contrastPreference
                    )
                } else {
                    foreground = baseStyle.foreground
                }
                let ratio = TileLabelContrastAdvisor.contrastRatio(
                    foreground: foreground,
                    background: baseStyle.background
                )
                if let current = minimum {
                    minimum = min(current, ratio)
                } else {
                    minimum = ratio
                }
            }
        }
        return minimum
    }

    public var accessibilityLabel: String {
        "Game board, \(board.size) by \(board.size)"
    }

    public var accessibilityHint: String {
        var parts: [String] = []
        if let contrastPreference {
            let boostText = contrastPreference.autoBoostLowContrast ? "boost on" : "boost off"
            if let measured = measuredMinimumContrastRatio {
                parts.append("Contrast \(contrastPreference.standard.displayName), \(boostText), min \(String(format: "%.1f", measured)):1")
            } else {
                parts.append("Contrast \(contrastPreference.standard.displayName), \(boostText)")
            }
        }
        if let swipeSensitivitySnapshot {
            let diagonalText = swipeSensitivitySnapshot.allowDiagonalTolerance ? "diagonal on" : "diagonal off"
            parts.append("Swipe \(swipeSensitivitySnapshot.preset.displayName), \(Int(swipeSensitivitySnapshot.minimumDistance))pt, \(diagonalText)")
        }
        return parts.joined(separator: ". ")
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
                                accessibilityMode: accessibilityMode,
                                contrastPreference: contrastPreference,
                                isHighestTile: isHighestTile(row: row, column: column)
                            )
                        }
                    }
                }
            }
            .padding(8)
            .background(
                Color(
                    red: palette.resolvedPalette(for: accessibilityMode).boardBackground.red,
                    green: palette.resolvedPalette(for: accessibilityMode).boardBackground.green,
                    blue: palette.resolvedPalette(for: accessibilityMode).boardBackground.blue
                )
            )
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.black.opacity(0.12), lineWidth: 1)
            )
            .accessibilityElement(children: .contain)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityHint(accessibilityHint)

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
