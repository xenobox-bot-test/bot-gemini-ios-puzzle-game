import XCTest
@testable import PuzzleGameCore

final class EuclaseScoreRipplePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: EuclaseScoreRipplePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "EuclaseScoreRipplePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = EuclaseScoreRipplePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), EuclaseScoreRippleSettings())

        let custom = EuclaseScoreRippleSettings(
            isEnabled: true,
            style: .cascade,
            durationSeconds: 1.25,
            rippleRadius: 32.0,
            opacity: 0.88,
            minScoreDelta: 120,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), EuclaseScoreRippleSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = EuclaseScoreRippleSettings(
            durationSeconds: .infinity,
            rippleRadius: -0.0,
            opacity: -.infinity,
            minScoreDelta: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, EuclaseScoreRippleSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rippleRadius, EuclaseScoreRippleSettings.minRippleRadius)
        XCTAssertEqual(extreme.rippleRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, EuclaseScoreRippleSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, EuclaseScoreRippleSettings.maxAllowedScoreDelta)

        let nanValues = EuclaseScoreRippleSettings(
            durationSeconds: .nan,
            rippleRadius: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, EuclaseScoreRippleSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rippleRadius, EuclaseScoreRippleSettings.defaultRippleRadius)
        XCTAssertEqual(nanValues.opacity, EuclaseScoreRippleSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, EuclaseScoreRippleSettings.minAllowedScoreDelta)
    }

    func testResolvedRippleWhenDisabledOffOrBelowThreshold() {
        let disabled = EuclaseScoreRippleSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedRipple(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = EuclaseScoreRippleSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRipple(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = EuclaseScoreRippleSettings(isEnabled: true, style: .soft, minScoreDelta: 100)
        let belowPlan = settings.resolvedRipple(scoreDelta: 40, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rippleRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRippleAdaptsToReduceMotion() {
        let settings = EuclaseScoreRippleSettings(
            isEnabled: true,
            style: .cascade,
            durationSeconds: 1.4,
            rippleRadius: 24.0,
            opacity: 0.8,
            minScoreDelta: 20,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRipple(scoreDelta: 150, scaleMultiplier: 1.8, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rippleRadius, 24.0)
    }

    func testResolvedRippleHandlesNonFiniteAndNegativeZeroScale() {
        let settings = EuclaseScoreRippleSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.62,
            rippleRadius: 20.0,
            opacity: 0.72,
            minScoreDelta: 20,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRipple(scoreDelta: 100, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rippleRadius, 40.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRipple(scoreDelta: 100, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rippleRadius, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRipple(scoreDelta: 100, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rippleRadius, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRipple(scoreDelta: 100, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rippleRadius, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: EuclaseScoreRipplePreferences.storageKey)
        XCTAssertEqual(preferences.load(), EuclaseScoreRippleSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":20,"rippleRadius":0.5,"opacity":5,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: EuclaseScoreRipplePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, EuclaseScoreRippleSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rippleRadius, EuclaseScoreRippleSettings.minRippleRadius)
        XCTAssertEqual(loaded.opacity, EuclaseScoreRippleSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, EuclaseScoreRippleSettings.minAllowedScoreDelta)
    }
}
