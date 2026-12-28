import XCTest
@testable import PuzzleGameCore

final class AndalusiteScorePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AndalusiteScorePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AndalusiteScorePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AndalusiteScorePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AndalusiteScorePulseSettings())

        let custom = AndalusiteScorePulseSettings(
            isEnabled: true,
            style: .echo,
            durationSeconds: 0.85,
            scaleBoost: 0.35,
            opacity: 0.92,
            minScoreGain: 120,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AndalusiteScorePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AndalusiteScorePulseSettings(
            durationSeconds: .infinity,
            scaleBoost: -0.0,
            opacity: -.infinity,
            minScoreGain: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, AndalusiteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.scaleBoost, AndalusiteScorePulseSettings.minScaleBoost)
        XCTAssertEqual(extreme.scaleBoost.sign, .plus)
        XCTAssertEqual(extreme.opacity, AndalusiteScorePulseSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreGain, AndalusiteScorePulseSettings.maxAllowedScoreGain)

        let nanValues = AndalusiteScorePulseSettings(
            durationSeconds: .nan,
            scaleBoost: .nan,
            opacity: .nan,
            minScoreGain: -50
        )
        XCTAssertEqual(nanValues.durationSeconds, AndalusiteScorePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.scaleBoost, AndalusiteScorePulseSettings.defaultScaleBoost)
        XCTAssertEqual(nanValues.opacity, AndalusiteScorePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreGain, AndalusiteScorePulseSettings.minAllowedScoreGain)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = AndalusiteScorePulseSettings(isEnabled: false, style: .flare)
        XCTAssertFalse(disabled.resolvedPulse(scoreGain: 200, boostScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AndalusiteScorePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(scoreGain: 200, boostScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AndalusiteScorePulseSettings(isEnabled: true, style: .bronze, minScoreGain: 500)
        let belowPlan = settings.resolvedPulse(scoreGain: 100, boostScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = AndalusiteScorePulseSettings(
            isEnabled: true,
            style: .echo,
            durationSeconds: 0.75,
            scaleBoost: 0.4,
            opacity: 0.9,
            minScoreGain: 50,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(scoreGain: 100, boostScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .bronze)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.scaleBoost, 0.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AndalusiteScorePulseSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.46,
            scaleBoost: 0.2,
            opacity: 0.84,
            minScoreGain: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(scoreGain: 80, boostScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.scaleBoost, 0.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(scoreGain: 80, boostScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.scaleBoost, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(scoreGain: 80, boostScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.scaleBoost, 0.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(scoreGain: 80, boostScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.scaleBoost, 0.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: AndalusiteScorePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), AndalusiteScorePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flare","durationSeconds":99,"scaleBoost":-1,"opacity":4,"minScoreGain":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AndalusiteScorePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flare)
        XCTAssertEqual(loaded.durationSeconds, AndalusiteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.scaleBoost, AndalusiteScorePulseSettings.minScaleBoost)
        XCTAssertEqual(loaded.opacity, AndalusiteScorePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreGain, AndalusiteScorePulseSettings.minAllowedScoreGain)
    }
}
