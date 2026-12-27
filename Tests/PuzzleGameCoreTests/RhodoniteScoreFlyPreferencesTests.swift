import XCTest
@testable import PuzzleGameCore

final class RhodoniteScoreFlyPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: RhodoniteScoreFlyPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "RhodoniteScoreFlyPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = RhodoniteScoreFlyPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), RhodoniteScoreFlySettings())

        let custom = RhodoniteScoreFlySettings(
            isEnabled: true,
            style: .popAndRise,
            travelPoints: 48.0,
            durationMs: 680.0,
            fontScale: 1.25,
            minScoreToShow: 25,
            respectsReduceMotion: false,
            emphasizesHighScore: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), RhodoniteScoreFlySettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = RhodoniteScoreFlySettings(
            travelPoints: .infinity,
            durationMs: -.infinity,
            fontScale: -0.0,
            minScoreToShow: 9999
        )
        XCTAssertEqual(extreme.travelPoints, RhodoniteScoreFlySettings.maxTravelPoints)
        XCTAssertEqual(extreme.durationMs, RhodoniteScoreFlySettings.minDurationMs)
        XCTAssertEqual(extreme.fontScale, RhodoniteScoreFlySettings.minFontScale)
        XCTAssertEqual(extreme.fontScale.sign, .plus)
        XCTAssertEqual(extreme.minScoreToShow, RhodoniteScoreFlySettings.maxAllowedScoreToShow)

        let nanValues = RhodoniteScoreFlySettings(
            travelPoints: .nan,
            durationMs: .nan,
            fontScale: .nan,
            minScoreToShow: -10
        )
        XCTAssertEqual(nanValues.travelPoints, RhodoniteScoreFlySettings.defaultTravelPoints)
        XCTAssertEqual(nanValues.durationMs, RhodoniteScoreFlySettings.defaultDurationMs)
        XCTAssertEqual(nanValues.fontScale, RhodoniteScoreFlySettings.defaultFontScale)
        XCTAssertEqual(nanValues.minScoreToShow, RhodoniteScoreFlySettings.minAllowedScoreToShow)
    }

    func testResolvedFlyPlanWhenDisabledOffOrBelowThreshold() {
        let disabled = RhodoniteScoreFlySettings(isEnabled: false, style: .drift)
        XCTAssertFalse(disabled.resolvedFlyPlan(scoreDelta: 100, emphasisMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = RhodoniteScoreFlySettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlyPlan(scoreDelta: 100, emphasisMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let normal = RhodoniteScoreFlySettings(isEnabled: true, style: .floatUp, minScoreToShow: 20)
        let belowPlan = normal.resolvedFlyPlan(scoreDelta: 10, emphasisMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.travelPoints.sign, .plus)
    }

    func testResolvedFlyPlanAdaptsToReduceMotion() {
        let settings = RhodoniteScoreFlySettings(
            isEnabled: true,
            style: .popAndRise,
            travelPoints: 60.0,
            durationMs: 700.0,
            fontScale: 1.3,
            minScoreToShow: 10,
            respectsReduceMotion: true,
            emphasizesHighScore: true
        )
        let plan = settings.resolvedFlyPlan(scoreDelta: 150, emphasisMultiplier: 1.4, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .floatUp)
        XCTAssertEqual(plan.travelPoints, RhodoniteScoreFlySettings.minTravelPoints)
        XCTAssertEqual(plan.durationMs, 360.0)
        XCTAssertEqual(plan.fontScale, 1.3, accuracy: 0.001)
    }

    func testResolvedFlyPlanHandlesNonFiniteAndNegativeZeroMultiplier() {
        let settings = RhodoniteScoreFlySettings(
            isEnabled: true,
            style: .drift,
            travelPoints: 30.0,
            durationMs: 500.0,
            fontScale: 1.0,
            minScoreToShow: 10,
            respectsReduceMotion: false,
            emphasizesHighScore: true
        )
        let infPlan = settings.resolvedFlyPlan(scoreDelta: 120, emphasisMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.travelPoints, 48.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.fontScale, 1.8, accuracy: 0.001)

        let nanPlan = settings.resolvedFlyPlan(scoreDelta: 50, emphasisMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.travelPoints, 30.0, accuracy: 0.001)
        XCTAssertEqual(nanPlan.fontScale, 1.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlyPlan(scoreDelta: 50, emphasisMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.travelPoints, 24.0, accuracy: 0.001)
        XCTAssertEqual(negZeroPlan.fontScale, 0.8, accuracy: 0.001)
    }
}
