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

public extension PuzzleThemePalette {
    func resolvedPalette(for accessibilityMode: TilePaletteMode) -> PuzzleThemePalette {
        switch accessibilityMode {
        case .highContrast:
            return PuzzleThemePalette.forTheme(.highContrast)
        case .standard, .deuteranopia, .protanopia, .tritanopia:
            return self
        }
    }

    func tileStyle(for value: Int, accessibilityMode: TilePaletteMode) -> TileStyle {
        if accessibilityMode == .highContrast {
            return PuzzleThemePalette.forTheme(.highContrast).tileStyle(for: value)
        }
        let base = tileStyle(for: value)
        guard !base.isEmpty else {
            return base
        }
        switch accessibilityMode {
        case .standard, .highContrast:
            return base
        case .deuteranopia:
            return accessibleStyle(base: base, background: deuteranopiaColor(for: value))
        case .protanopia:
            return accessibleStyle(base: base, background: protanopiaColor(for: value))
        case .tritanopia:
            return accessibleStyle(base: base, background: tritanopiaColor(for: value))
        }
    }

    private func accessibleStyle(base: TileStyle, background: TileColorRGB) -> TileStyle {
        let luminance = (0.299 * background.red) + (0.587 * background.green) + (0.114 * background.blue)
        let foreground = luminance > 0.55
            ? TileColorRGB(red: 0.08, green: 0.08, blue: 0.10)
            : TileColorRGB(red: 0.99, green: 0.99, blue: 1.00)
        return TileStyle(
            value: base.value,
            displayText: base.displayText,
            background: background,
            foreground: foreground,
            fontScale: base.fontScale,
            isEmpty: false
        )
    }

    private func deuteranopiaColor(for value: Int) -> TileColorRGB {
        switch value {
        case 2: return TileColorRGB(red: 0.90, green: 0.93, blue: 0.98)
        case 4: return TileColorRGB(red: 0.72, green: 0.83, blue: 0.96)
        case 8: return TileColorRGB(red: 0.34, green: 0.60, blue: 0.89)
        case 16: return TileColorRGB(red: 0.12, green: 0.41, blue: 0.78)
        case 32: return TileColorRGB(red: 0.96, green: 0.80, blue: 0.35)
        case 64: return TileColorRGB(red: 0.88, green: 0.62, blue: 0.10)
        default: return TileColorRGB(red: 0.58, green: 0.36, blue: 0.04)
        }
    }

    private func protanopiaColor(for value: Int) -> TileColorRGB {
        switch value {
        case 2: return TileColorRGB(red: 0.92, green: 0.94, blue: 0.98)
        case 4: return TileColorRGB(red: 0.70, green: 0.82, blue: 0.96)
        case 8: return TileColorRGB(red: 0.25, green: 0.52, blue: 0.86)
        case 16: return TileColorRGB(red: 0.09, green: 0.33, blue: 0.68)
        case 32: return TileColorRGB(red: 0.95, green: 0.84, blue: 0.28)
        case 64: return TileColorRGB(red: 0.83, green: 0.68, blue: 0.09)
        default: return TileColorRGB(red: 0.46, green: 0.38, blue: 0.05)
        }
    }

    private func tritanopiaColor(for value: Int) -> TileColorRGB {
        switch value {
        case 2: return TileColorRGB(red: 0.97, green: 0.91, blue: 0.91)
        case 4: return TileColorRGB(red: 0.94, green: 0.74, blue: 0.76)
        case 8: return TileColorRGB(red: 0.86, green: 0.36, blue: 0.42)
        case 16: return TileColorRGB(red: 0.72, green: 0.16, blue: 0.24)
        case 32: return TileColorRGB(red: 0.34, green: 0.76, blue: 0.78)
        case 64: return TileColorRGB(red: 0.12, green: 0.56, blue: 0.60)
        default: return TileColorRGB(red: 0.06, green: 0.34, blue: 0.38)
        }
    }
}
