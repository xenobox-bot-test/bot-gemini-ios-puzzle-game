import XCTest
@testable import PuzzleGameCore

final class HematiteScorePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HematiteScorePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HematiteScorePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HematiteScorePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HematiteScorePulseSettings())

        let custom = HematiteScorePulseSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.15,
            pulseSpread: 8.5,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HematiteScorePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HematiteScorePulseSettings(
            durationSeconds: .infinity,
            pulseSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, HematiteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseSpread, HematiteScorePulseSettings.minPulseSpread)
        XCTAssertEqual(extreme.pulseSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, HematiteScorePulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, HematiteScorePulseSettings.maxAllowedComboCount)

        let nanValues = HematiteScorePulseSettings(
            durationSeconds: .nan,
            pulseSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HematiteScorePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseSpread, HematiteScorePulseSettings.defaultPulseSpread)
        XCTAssertEqual(nanValues.opacity, HematiteScorePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, HematiteScorePulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = HematiteScorePulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HematiteScorePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HematiteScorePulseSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = HematiteScorePulseSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.2,
            pulseSpread: 7.6,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseSpread, 7.6)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HematiteScorePulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.53,
            pulseSpread: 5.4,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseSpread, 10.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseSpread, 2.7, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseSpread, 5.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseSpread, 2.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: HematiteScorePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), HematiteScorePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HematiteScorePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, HematiteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseSpread, HematiteScorePulseSettings.minPulseSpread)
        XCTAssertEqual(loaded.opacity, HematiteScorePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, HematiteScorePulseSettings.minAllowedComboCount)
    }
}
