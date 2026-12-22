public struct PuzzleThemePalette: Equatable, Sendable {
    public let theme: PuzzleTheme
    public let boardBackground: TileColorRGB
    public let emptyTileBackground: TileColorRGB
    public let primaryText: TileColorRGB
    public let secondaryText: TileColorRGB

    public init(
        theme: PuzzleTheme,
        boardBackground: TileColorRGB,
        emptyTileBackground: TileColorRGB,
        primaryText: TileColorRGB,
        secondaryText: TileColorRGB
    ) {
        self.theme = theme
        self.boardBackground = boardBackground
        self.emptyTileBackground = emptyTileBackground
        self.primaryText = primaryText
        self.secondaryText = secondaryText
    }

    public static func forTheme(_ theme: PuzzleTheme) -> PuzzleThemePalette {
        switch theme {
        case .classic:
            return PuzzleThemePalette(
                theme: .classic,
                boardBackground: TileColorRGB(red: 0.73, green: 0.68, blue: 0.63),
                emptyTileBackground: TileColorRGB(red: 0.80, green: 0.76, blue: 0.71),
                primaryText: TileColorRGB(red: 0.47, green: 0.43, blue: 0.40),
                secondaryText: TileColorRGB(red: 0.98, green: 0.97, blue: 0.95)
            )
        case .highContrast:
            return PuzzleThemePalette(
                theme: .highContrast,
                boardBackground: TileColorRGB(red: 0.05, green: 0.05, blue: 0.05),
                emptyTileBackground: TileColorRGB(red: 0.16, green: 0.16, blue: 0.16),
                primaryText: TileColorRGB(red: 1.00, green: 1.00, blue: 1.00),
                secondaryText: TileColorRGB(red: 0.00, green: 0.00, blue: 0.00)
            )
        case .dark:
            return PuzzleThemePalette(
                theme: .dark,
                boardBackground: TileColorRGB(red: 0.11, green: 0.12, blue: 0.15),
                emptyTileBackground: TileColorRGB(red: 0.19, green: 0.21, blue: 0.26),
                primaryText: TileColorRGB(red: 0.93, green: 0.95, blue: 0.98),
                secondaryText: TileColorRGB(red: 0.67, green: 0.71, blue: 0.78)
            )
        }
    }

    public func tileStyle(for value: Int) -> TileStyle {
        let base = TileStyle.forValue(value)
        switch theme {
        case .classic:
            return base
        case .highContrast:
            if base.isEmpty {
                return TileStyle(
                    value: 0,
                    displayText: "",
                    background: emptyTileBackground,
                    foreground: primaryText,
                    fontScale: .regular,
                    isEmpty: true
                )
            }
            let background = highContrastBackground(for: base.value)
            let foreground = base.value <= 4 ? secondaryText : primaryText
            return TileStyle(
                value: base.value,
                displayText: base.displayText,
                background: background,
                foreground: foreground,
                fontScale: base.fontScale,
                isEmpty: false
            )
        case .dark:
            if base.isEmpty {
                return TileStyle(
                    value: 0,
                    displayText: "",
                    background: emptyTileBackground,
                    foreground: secondaryText,
                    fontScale: .regular,
                    isEmpty: true
                )
            }
            let background = darkBackground(for: base.value)
            return TileStyle(
                value: base.value,
                displayText: base.displayText,
                background: background,
                foreground: primaryText,
                fontScale: base.fontScale,
                isEmpty: false
            )
        }
    }

    private func highContrastBackground(for value: Int) -> TileColorRGB {
        switch value {
        case 2:
            return TileColorRGB(red: 1.00, green: 1.00, blue: 0.40)
        case 4:
            return TileColorRGB(red: 0.40, green: 1.00, blue: 1.00)
        case 8:
            return TileColorRGB(red: 0.00, green: 0.35, blue: 0.90)
        case 16:
            return TileColorRGB(red: 0.65, green: 0.15, blue: 0.85)
        case 32:
            return TileColorRGB(red: 0.85, green: 0.10, blue: 0.25)
        case 64:
            return TileColorRGB(red: 0.00, green: 0.55, blue: 0.25)
        default:
            return TileColorRGB(red: 0.12, green: 0.12, blue: 0.12)
        }
    }

    private func darkBackground(for value: Int) -> TileColorRGB {
        switch value {
        case 2:
            return TileColorRGB(red: 0.26, green: 0.30, blue: 0.38)
        case 4:
            return TileColorRGB(red: 0.30, green: 0.36, blue: 0.48)
        case 8:
            return TileColorRGB(red: 0.65, green: 0.39, blue: 0.22)
        case 16:
            return TileColorRGB(red: 0.72, green: 0.32, blue: 0.20)
        case 32:
            return TileColorRGB(red: 0.76, green: 0.24, blue: 0.22)
        case 64:
            return TileColorRGB(red: 0.80, green: 0.19, blue: 0.15)
        default:
            return TileColorRGB(red: 0.58, green: 0.46, blue: 0.14)
        }
    }
}
