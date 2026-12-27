import XCTest
@testable import PuzzleGameCore

final class BloodstoneScorePopPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BloodstoneScorePopPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BloodstoneScorePopPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BloodstoneScorePopPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BloodstoneScorePopSettings())

        let custom = BloodstoneScorePopSettings(
            isEnabled: true,
            style: .elastic,
            durationSeconds: 0.85,
            scalePeak: 1.4,
            opacity: 0.88,
            minScoreGain: 50,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BloodstoneScorePopSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BloodstoneScorePopSettings(
            durationSeconds: .infinity,
            scalePeak: -0.0,
            opacity: -.infinity,
            minScoreGain: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, BloodstoneScorePopSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.scalePeak, BloodstoneScorePopSettings.minScalePeak)
        XCTAssertEqual(extreme.scalePeak.sign, .plus)
        XCTAssertEqual(extreme.opacity, BloodstoneScorePopSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreGain, BloodstoneScorePopSettings.maxAllowedScoreGain)

        let nanValues = BloodstoneScorePopSettings(
            durationSeconds: .nan,
            scalePeak: .nan,
            opacity: .nan,
            minScoreGain: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, BloodstoneScorePopSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.scalePeak, BloodstoneScorePopSettings.defaultScalePeak)
        XCTAssertEqual(nanValues.opacity, BloodstoneScorePopSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreGain, BloodstoneScorePopSettings.minAllowedScoreGain)
    }

    func testResolvedPopWhenDisabledOffOrBelowThreshold() {
        let disabled = BloodstoneScorePopSettings(isEnabled: false, style: .floatUp)
        XCTAssertFalse(disabled.resolvedPop(scoreGain: 100, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BloodstoneScorePopSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPop(scoreGain: 100, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BloodstoneScorePopSettings(isEnabled: true, style: .crisp, minScoreGain: 50)
        let belowPlan = settings.resolvedPop(scoreGain: 20, durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPopAdaptsToReduceMotion() {
        let settings = BloodstoneScorePopSettings(
            isEnabled: true,
            style: .elastic,
            durationSeconds: 0.7,
            scalePeak: 1.35,
            opacity: 0.9,
            minScoreGain: 20,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPop(scoreGain: 80, durationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .crisp)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.scalePeak, 1.0)
    }

    func testResolvedPopHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BloodstoneScorePopSettings(
            isEnabled: true,
            style: .floatUp,
            durationSeconds: 0.6,
            scalePeak: 1.2,
            opacity: 0.94,
            minScoreGain: 10,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPop(scoreGain: 40, durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.durationSeconds, 1.2, accuracy: 0.001)

        let nanPlan = settings.resolvedPop(scoreGain: 40, durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.durationSeconds, 0.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPop(scoreGain: 40, durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.durationSeconds, 0.3, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: BloodstoneScorePopPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BloodstoneScorePopSettings())

        let outOfRange = #"{"isEnabled":true,"style":"elastic","durationSeconds":99,"scalePeak":-5,"opacity":4,"minScoreGain":-20,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BloodstoneScorePopPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .elastic)
        XCTAssertEqual(loaded.durationSeconds, BloodstoneScorePopSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.scalePeak, BloodstoneScorePopSettings.minScalePeak)
        XCTAssertEqual(loaded.opacity, BloodstoneScorePopSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreGain, BloodstoneScorePopSettings.minAllowedScoreGain)
    }
}
