import XCTest
@testable import PuzzleGameCore

final class AdamiteScoreRipplePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AdamiteScoreRipplePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AdamiteScoreRipplePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AdamiteScoreRipplePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AdamiteScoreRippleSettings())

        let custom = AdamiteScoreRippleSettings(
            isEnabled: true,
            style: .cascade,
            durationSeconds: 0.92,
            rippleRadius: 42.0,
            opacity: 0.88,
            minScoreDelta: 120,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AdamiteScoreRippleSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AdamiteScoreRippleSettings(
            durationSeconds: .infinity,
            rippleRadius: -0.0,
            opacity: -.infinity,
            minScoreDelta: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, AdamiteScoreRippleSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rippleRadius, AdamiteScoreRippleSettings.minRippleRadius)
        XCTAssertEqual(extreme.rippleRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, AdamiteScoreRippleSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, AdamiteScoreRippleSettings.maxAllowedScoreDelta)

        let nanValues = AdamiteScoreRippleSettings(
            durationSeconds: .nan,
            rippleRadius: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, AdamiteScoreRippleSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rippleRadius, AdamiteScoreRippleSettings.defaultRippleRadius)
        XCTAssertEqual(nanValues.opacity, AdamiteScoreRippleSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, AdamiteScoreRippleSettings.minAllowedScoreDelta)
    }

    func testResolvedRippleWhenDisabledOffOrBelowThreshold() {
        let disabled = AdamiteScoreRippleSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedRipple(scoreDelta: 100, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AdamiteScoreRippleSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRipple(scoreDelta: 100, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AdamiteScoreRippleSettings(isEnabled: true, style: .delicate, minScoreDelta: 150)
        let belowPlan = settings.resolvedRipple(scoreDelta: 50, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRippleAdaptsToReduceMotion() {
        let settings = AdamiteScoreRippleSettings(
            isEnabled: true,
            style: .cascade,
            durationSeconds: 0.7,
            rippleRadius: 30.0,
            opacity: 0.85,
            minScoreDelta: 50,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRipple(scoreDelta: 100, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .delicate)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rippleRadius, 0.0)
    }

    func testResolvedRippleHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AdamiteScoreRippleSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.48,
            rippleRadius: 20.0,
            opacity: 0.76,
            minScoreDelta: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRipple(scoreDelta: 100, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rippleRadius, 40.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRipple(scoreDelta: 100, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rippleRadius, 20.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRipple(scoreDelta: 100, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rippleRadius, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRipple(scoreDelta: 100, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rippleRadius, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: AdamiteScoreRipplePreferences.storageKey)
        XCTAssertEqual(preferences.load(), AdamiteScoreRippleSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":99,"rippleRadius":-10,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AdamiteScoreRipplePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, AdamiteScoreRippleSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rippleRadius, AdamiteScoreRippleSettings.minRippleRadius)
        XCTAssertEqual(loaded.opacity, AdamiteScoreRippleSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, AdamiteScoreRippleSettings.minAllowedScoreDelta)
    }
}
