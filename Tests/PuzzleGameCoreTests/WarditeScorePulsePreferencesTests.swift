import XCTest
@testable import PuzzleGameCore

final class WarditeScorePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: WarditeScorePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "WarditeScorePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = WarditeScorePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), WarditeScorePulseSettings())

        let custom = WarditeScorePulseSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.78,
            scaleBoost: 1.24,
            opacity: 0.94,
            minScoreDelta: 100,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), WarditeScorePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = WarditeScorePulseSettings(
            durationSeconds: .infinity,
            scaleBoost: -0.0,
            opacity: -.infinity,
            minScoreDelta: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, WarditeScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.scaleBoost, WarditeScorePulseSettings.minScaleBoost)
        XCTAssertEqual(extreme.scaleBoost.sign, .plus)
        XCTAssertEqual(extreme.opacity, WarditeScorePulseSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, WarditeScorePulseSettings.maxAllowedScoreDelta)

        let nanValues = WarditeScorePulseSettings(
            durationSeconds: .nan,
            scaleBoost: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, WarditeScorePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.scaleBoost, WarditeScorePulseSettings.defaultScaleBoost)
        XCTAssertEqual(nanValues.opacity, WarditeScorePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, WarditeScorePulseSettings.minAllowedScoreDelta)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = WarditeScorePulseSettings(isEnabled: false, style: .doubleBeat)
        XCTAssertFalse(disabled.resolvedPulse(scoreDelta: 100, pulseMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = WarditeScorePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(scoreDelta: 100, pulseMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = WarditeScorePulseSettings(isEnabled: true, style: .steady, minScoreDelta: 120)
        let belowPlan = settings.resolvedPulse(scoreDelta: 40, pulseMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = WarditeScorePulseSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.72,
            scaleBoost: 1.2,
            opacity: 0.88,
            minScoreDelta: 50,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(scoreDelta: 100, pulseMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .steady)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.scaleBoost, 1.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroMultiplier() {
        let settings = WarditeScorePulseSettings(
            isEnabled: true,
            style: .doubleBeat,
            durationSeconds: 0.42,
            scaleBoost: 1.2,
            opacity: 0.84,
            minScoreDelta: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(scoreDelta: 100, pulseMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.scaleBoost, 1.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(scoreDelta: 100, pulseMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.scaleBoost, 1.2, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(scoreDelta: 100, pulseMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.scaleBoost, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(scoreDelta: 100, pulseMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.scaleBoost, 1.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: WarditeScorePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), WarditeScorePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"doubleBeat","durationSeconds":99,"scaleBoost":0.1,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: WarditeScorePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .doubleBeat)
        XCTAssertEqual(loaded.durationSeconds, WarditeScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.scaleBoost, WarditeScorePulseSettings.minScaleBoost)
        XCTAssertEqual(loaded.opacity, WarditeScorePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, WarditeScorePulseSettings.minAllowedScoreDelta)
    }
}
