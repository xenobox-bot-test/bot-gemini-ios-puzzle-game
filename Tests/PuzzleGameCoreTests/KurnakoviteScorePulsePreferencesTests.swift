import XCTest
@testable import PuzzleGameCore

final class KurnakoviteScorePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KurnakoviteScorePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KurnakoviteScorePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KurnakoviteScorePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KurnakoviteScorePulseSettings())

        let custom = KurnakoviteScorePulseSettings(
            isEnabled: true,
            style: .beam,
            durationSeconds: 0.78,
            scalePeak: 1.32,
            opacity: 0.92,
            minScoreGain: 32,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KurnakoviteScorePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KurnakoviteScorePulseSettings(
            durationSeconds: .infinity,
            scalePeak: -0.0,
            opacity: -.infinity,
            minScoreGain: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, KurnakoviteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.scalePeak, KurnakoviteScorePulseSettings.minScalePeak)
        XCTAssertEqual(extreme.scalePeak.sign, .plus)
        XCTAssertEqual(extreme.opacity, KurnakoviteScorePulseSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreGain, KurnakoviteScorePulseSettings.maxAllowedScoreGain)

        let nanValues = KurnakoviteScorePulseSettings(
            durationSeconds: .nan,
            scalePeak: .nan,
            opacity: .nan,
            minScoreGain: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, KurnakoviteScorePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.scalePeak, KurnakoviteScorePulseSettings.defaultScalePeak)
        XCTAssertEqual(nanValues.opacity, KurnakoviteScorePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreGain, KurnakoviteScorePulseSettings.minAllowedScoreGain)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = KurnakoviteScorePulseSettings(isEnabled: false, style: .swell)
        XCTAssertFalse(disabled.resolvedPulse(scoreGain: 64, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KurnakoviteScorePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(scoreGain: 64, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = KurnakoviteScorePulseSettings(isEnabled: true, style: .tap, minScoreGain: 16)
        let belowPlan = settings.resolvedPulse(scoreGain: 8, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = KurnakoviteScorePulseSettings(
            isEnabled: true,
            style: .beam,
            durationSeconds: 0.72,
            scalePeak: 1.25,
            opacity: 0.85,
            minScoreGain: 8,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(scoreGain: 32, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .tap)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.scalePeak, 1.0, accuracy: 0.001)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = KurnakoviteScorePulseSettings(
            isEnabled: true,
            style: .swell,
            durationSeconds: 0.44,
            scalePeak: 1.2,
            opacity: 0.84,
            minScoreGain: 8,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(scoreGain: 16, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.scalePeak, 1.3, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(scoreGain: 16, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.scalePeak, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(scoreGain: 16, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.scalePeak, 1.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: KurnakoviteScorePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), KurnakoviteScorePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"swell","durationSeconds":99,"scalePeak":0.2,"opacity":4,"minScoreGain":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KurnakoviteScorePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .swell)
        XCTAssertEqual(loaded.durationSeconds, KurnakoviteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.scalePeak, KurnakoviteScorePulseSettings.minScalePeak)
        XCTAssertEqual(loaded.opacity, KurnakoviteScorePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreGain, KurnakoviteScorePulseSettings.minAllowedScoreGain)
    }
}
