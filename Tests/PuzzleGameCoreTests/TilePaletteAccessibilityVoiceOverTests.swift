import XCTest
@testable import PuzzleGameCore

#if canImport(SwiftUI)
@available(macOS 11.0, iOS 14.0, *)
final class TilePaletteAccessibilityVoiceOverTests: XCTestCase {
    func testTilePaletteCardVisualAndVoiceOverStates() {
        let standardCard = TilePaletteAccessibilityCardView(
            snapshot: TilePaletteAccessibilitySnapshot(
                paletteMode: .standard,
                usesBoldLabels: false,
                reducesMotion: false
            )
        )
        XCTAssertEqual(standardCard.visualState, .standard)
        XCTAssertEqual(standardCard.summaryText, "Standard")
        XCTAssertEqual(standardCard.accessibilitySummary, "Display and accessibility: Standard")
        XCTAssertEqual(standardCard.accessibilityHint, "Choose a palette mode or toggle bold labels and reduced motion")

        let enhancedCard = TilePaletteAccessibilityCardView(
            snapshot: TilePaletteAccessibilitySnapshot(
                paletteMode: .highContrast,
                usesBoldLabels: true,
                reducesMotion: true
            )
        )
        XCTAssertEqual(enhancedCard.visualState, .enhanced)
        XCTAssertEqual(enhancedCard.summaryText, "High Contrast · Bold · Reduced Motion")
        XCTAssertEqual(enhancedCard.accessibilitySummary, "Display and accessibility: High Contrast · Bold · Reduced Motion")
        XCTAssertEqual(enhancedCard.accessibilityHint, "Enhanced display options active. Choose a palette mode or toggle bold labels and reduced motion")
    }

    func testTilePaletteErrorBannerAccessibilitySummary() {
        let banner = TilePaletteAccessibilityErrorBannerView(error: .corruptedData)
        XCTAssertEqual(banner.accessibilitySummary, "Display and accessibility error: \(TilePaletteAccessibilityError.corruptedData.userFacingMessage)")
        XCTAssertEqual(banner.accessibilityHint, "Reset to restore display and accessibility settings")
    }
}
#endif
