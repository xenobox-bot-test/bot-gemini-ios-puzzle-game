import XCTest
@testable import PuzzleGameCore

final class ScapoliteScorePopPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ScapoliteScorePopPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ScapoliteScorePopPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ScapoliteScorePopPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ScapoliteScorePopSettings())

        let custom = ScapoliteScorePopSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.65,
            scalePeak: 1.4,
            opacity: 0.94,
            minScoreDelta: 32,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ScapoliteScorePopSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ScapoliteScorePopSettings(
            durationSeconds: .infinity,
            scalePeak: -0.0,
            opacity: -.infinity,
            minScoreDelta: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, ScapoliteScorePopSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.scalePeak, ScapoliteScorePopSettings.minScalePeak)
        XCTAssertEqual(extreme.scalePeak.sign, .plus)
        XCTAssertEqual(extreme.opacity, ScapoliteScorePopSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, ScapoliteScorePopSettings.maxAllowedScoreDelta)

        let nanValues = ScapoliteScorePopSettings(
            durationSeconds: .nan,
            scalePeak: .nan,
            opacity: .nan,
            minScoreDelta: -10
        )
        XCTAssertEqual(nanValues.durationSeconds, ScapoliteScorePopSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.scalePeak, ScapoliteScorePopSettings.defaultScalePeak)
        XCTAssertEqual(nanValues.opacity, ScapoliteScorePopSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, ScapoliteScorePopSettings.minAllowedScoreDelta)
    }

    func testResolvedPopWhenDisabledOffOrBelowThreshold() {
        let disabled = ScapoliteScorePopSettings(isEnabled: false, style: .spring)
        XCTAssertFalse(disabled.resolvedPop(scoreDelta: 64, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ScapoliteScorePopSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPop(scoreDelta: 64, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ScapoliteScorePopSettings(isEnabled: true, style: .bump, minScoreDelta: 16)
        let belowPlan = settings.resolvedPop(scoreDelta: 8, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPopAdaptsToReduceMotion() {
        let settings = ScapoliteScorePopSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.55,
            scalePeak: 1.35,
            opacity: 0.85,
            minScoreDelta: 8,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPop(scoreDelta: 32, scaleMultiplier: 1.4, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .bump)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.scalePeak, 1.0, accuracy: 0.001)
    }

    func testResolvedPopHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ScapoliteScorePopSettings(
            isEnabled: true,
            style: .spring,
            durationSeconds: 0.38,
            scalePeak: 1.2,
            opacity: 0.88,
            minScoreDelta: 8,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPop(scoreDelta: 16, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.scalePeak, 1.3, accuracy: 0.001)

        let nanPlan = settings.resolvedPop(scoreDelta: 16, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.scalePeak, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPop(scoreDelta: 16, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.scalePeak, 1.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ScapoliteScorePopPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ScapoliteScorePopSettings())

        let outOfRange = #"{"isEnabled":true,"style":"spring","durationSeconds":99,"scalePeak":0.2,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ScapoliteScorePopPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .spring)
        XCTAssertEqual(loaded.durationSeconds, ScapoliteScorePopSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.scalePeak, ScapoliteScorePopSettings.minScalePeak)
        XCTAssertEqual(loaded.opacity, ScapoliteScorePopSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, ScapoliteScorePopSettings.minAllowedScoreDelta)
    }
}
