import XCTest
@testable import PuzzleGameCore

final class GermaniteHintPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GermaniteHintPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GermaniteHintPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GermaniteHintPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GermaniteHintPulseSettings())

        let custom = GermaniteHintPulseSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.4,
            pulseRadius: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GermaniteHintPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GermaniteHintPulseSettings(
            durationSeconds: .infinity,
            pulseRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, GermaniteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseRadius, GermaniteHintPulseSettings.minPulseRadius)
        XCTAssertEqual(extreme.pulseRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, GermaniteHintPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, GermaniteHintPulseSettings.maxAllowedComboCount)

        let nanValues = GermaniteHintPulseSettings(
            durationSeconds: .nan,
            pulseRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, GermaniteHintPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseRadius, GermaniteHintPulseSettings.defaultPulseRadius)
        XCTAssertEqual(nanValues.opacity, GermaniteHintPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, GermaniteHintPulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = GermaniteHintPulseSettings(isEnabled: false, style: .steady)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GermaniteHintPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GermaniteHintPulseSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = GermaniteHintPulseSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.2,
            pulseRadius: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseRadius, 4.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GermaniteHintPulseSettings(
            isEnabled: true,
            style: .steady,
            durationSeconds: 0.68,
            pulseRadius: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseRadius, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseRadius, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseRadius, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseRadius, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: GermaniteHintPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), GermaniteHintPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"steady","durationSeconds":25,"pulseRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GermaniteHintPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .steady)
        XCTAssertEqual(loaded.durationSeconds, GermaniteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseRadius, GermaniteHintPulseSettings.minPulseRadius)
        XCTAssertEqual(loaded.opacity, GermaniteHintPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, GermaniteHintPulseSettings.minAllowedComboCount)
    }
}
