public struct TileColorRGB: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

public enum TileFontScale: Equatable, Sendable {
    case regular
    case compact
    case condensed
    case micro
}

public struct TileStyle: Equatable, Sendable {
    public let value: Int
    public let displayText: String
    public let background: TileColorRGB
    public let foreground: TileColorRGB
    public let fontScale: TileFontScale
    public let isEmpty: Bool

    public static func forValue(_ value: Int) -> TileStyle {
        if value <= 0 {
            return TileStyle(
                value: 0,
                displayText: "",
                background: TileColorRGB(red: 0.80, green: 0.76, blue: 0.71),
                foreground: TileColorRGB(red: 0.47, green: 0.43, blue: 0.40),
                fontScale: .regular,
                isEmpty: true
            )
        }

        let darkText = TileColorRGB(red: 0.47, green: 0.43, blue: 0.40)
        let lightText = TileColorRGB(red: 0.98, green: 0.97, blue: 0.95)
        let background = backgroundColor(for: value)
        let foreground = value <= 4 ? darkText : lightText
        let fontScale = fontScale(for: value)

        return TileStyle(
            value: value,
            displayText: "\(value)",
            background: background,
            foreground: foreground,
            fontScale: fontScale,
            isEmpty: false
        )
    }

    private static func fontScale(for value: Int) -> TileFontScale {
        if value < 100 {
            return .regular
        }
        if value < 1000 {
            return .compact
        }
        if value < 10_000 {
            return .condensed
        }
        return .micro
    }

    private static func backgroundColor(for value: Int) -> TileColorRGB {
        switch value {
        case 2:
            return TileColorRGB(red: 0.93, green: 0.89, blue: 0.85)
        case 4:
            return TileColorRGB(red: 0.93, green: 0.88, blue: 0.78)
        case 8:
            return TileColorRGB(red: 0.95, green: 0.69, blue: 0.47)
        case 16:
            return TileColorRGB(red: 0.96, green: 0.58, blue: 0.39)
        case 32:
            return TileColorRGB(red: 0.96, green: 0.49, blue: 0.37)
        case 64:
            return TileColorRGB(red: 0.96, green: 0.37, blue: 0.23)
        case 128:
            return TileColorRGB(red: 0.93, green: 0.81, blue: 0.45)
        case 256:
            return TileColorRGB(red: 0.93, green: 0.80, blue: 0.38)
        case 512:
            return TileColorRGB(red: 0.93, green: 0.78, blue: 0.31)
        case 1024:
            return TileColorRGB(red: 0.93, green: 0.77, blue: 0.25)
        case 2048:
            return TileColorRGB(red: 0.93, green: 0.76, blue: 0.18)
        default:
            return TileColorRGB(red: 0.24, green: 0.23, blue: 0.20)
        }
    }
}

public enum GameOverlayState: Equatable, Sendable {
    case hidden
    case won(finalScore: Int)
    case gameOver(finalScore: Int)

    public static func from(board: GameBoard) -> GameOverlayState {
        switch board.status {
        case .playing:
            return .hidden
        case .won:
            return .won(finalScore: board.score)
        case .lost:
            return .gameOver(finalScore: board.score)
        }
    }
}
