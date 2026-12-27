import XCTest
@testable import PuzzleGameCore

final class AgateTurnBannerPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AgateTurnBannerPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AgateTurnBannerPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AgateTurnBannerPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AgateTurnBannerSettings())

        let custom = AgateTurnBannerSettings(
            isEnabled: true,
            style: .ribbon,
            displaySeconds: 2.0,
            slideOffsetPoints: 28.0,
            opacity: 0.85,
            turnInterval: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AgateTurnBannerSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AgateTurnBannerSettings(
            displaySeconds: .infinity,
            slideOffsetPoints: -0.0,
            opacity: -.infinity,
            turnInterval: 999
        )
        XCTAssertEqual(extreme.displaySeconds, AgateTurnBannerSettings.maxDisplaySeconds)
        XCTAssertEqual(extreme.slideOffsetPoints, 0.0)
        XCTAssertEqual(extreme.slideOffsetPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, AgateTurnBannerSettings.minOpacity)
        XCTAssertEqual(extreme.turnInterval, AgateTurnBannerSettings.maxAllowedTurnInterval)

        let nanValues = AgateTurnBannerSettings(
            displaySeconds: .nan,
            slideOffsetPoints: .nan,
            opacity: .nan,
            turnInterval: -5
        )
        XCTAssertEqual(nanValues.displaySeconds, AgateTurnBannerSettings.defaultDisplaySeconds)
        XCTAssertEqual(nanValues.slideOffsetPoints, AgateTurnBannerSettings.defaultSlideOffsetPoints)
        XCTAssertEqual(nanValues.opacity, AgateTurnBannerSettings.defaultOpacity)
        XCTAssertEqual(nanValues.turnInterval, AgateTurnBannerSettings.minAllowedTurnInterval)
    }

    func testResolvedBannerWhenDisabledOffOrNonMultipleTurn() {
        let disabled = AgateTurnBannerSettings(isEnabled: false, style: .badge)
        XCTAssertFalse(disabled.resolvedBanner(turnNumber: 5, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AgateTurnBannerSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBanner(turnNumber: 5, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AgateTurnBannerSettings(isEnabled: true, style: .strip, turnInterval: 5)
        let nonMultiple = settings.resolvedBanner(turnNumber: 4, durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(nonMultiple.isVisible)
        XCTAssertEqual(nonMultiple.displaySeconds.sign, .plus)

        XCTAssertFalse(settings.resolvedBanner(turnNumber: 0, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)
    }

    func testResolvedBannerAdaptsToReduceMotion() {
        let settings = AgateTurnBannerSettings(
            isEnabled: true,
            style: .ribbon,
            displaySeconds: 1.5,
            slideOffsetPoints: 24.0,
            opacity: 0.9,
            turnInterval: 5,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBanner(turnNumber: 10, durationScale: 1.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .strip)
        XCTAssertEqual(plan.slideOffsetPoints, 0.0)
        XCTAssertEqual(plan.displaySeconds, 1.5, accuracy: 0.001)
    }

    func testResolvedBannerHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AgateTurnBannerSettings(
            isEnabled: true,
            style: .badge,
            displaySeconds: 1.4,
            slideOffsetPoints: 16.0,
            opacity: 0.9,
            turnInterval: 5,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBanner(turnNumber: 5, durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.displaySeconds, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedBanner(turnNumber: 5, durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.displaySeconds, 1.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBanner(turnNumber: 5, durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.displaySeconds, 0.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: AgateTurnBannerPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AgateTurnBannerSettings())

        let outOfRange = #"{"isEnabled":true,"style":"badge","displaySeconds":99,"slideOffsetPoints":-10,"opacity":4,"turnInterval":-3,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AgateTurnBannerPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .badge)
        XCTAssertEqual(loaded.displaySeconds, AgateTurnBannerSettings.maxDisplaySeconds)
        XCTAssertEqual(loaded.slideOffsetPoints, AgateTurnBannerSettings.minSlideOffsetPoints)
        XCTAssertEqual(loaded.opacity, AgateTurnBannerSettings.maxOpacity)
        XCTAssertEqual(loaded.turnInterval, AgateTurnBannerSettings.minAllowedTurnInterval)
    }
}
