import XCTest
@testable import PuzzleGameCore

final class HowliteHintPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HowliteHintPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HowliteHintPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HowliteHintPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HowliteHintPulseSettings())

        let custom = HowliteHintPulseSettings(
            isEnabled: true,
            style: .chalk,
            durationSeconds: 1.14,
            pulseWidth: 8.8,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HowliteHintPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HowliteHintPulseSettings(
            durationSeconds: .infinity,
            pulseWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, HowliteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseWidth, HowliteHintPulseSettings.minPulseWidth)
        XCTAssertEqual(extreme.pulseWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, HowliteHintPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, HowliteHintPulseSettings.maxAllowedComboCount)

        let nanValues = HowliteHintPulseSettings(
            durationSeconds: .nan,
            pulseWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HowliteHintPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseWidth, HowliteHintPulseSettings.defaultPulseWidth)
        XCTAssertEqual(nanValues.opacity, HowliteHintPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, HowliteHintPulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = HowliteHintPulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HowliteHintPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HowliteHintPulseSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = HowliteHintPulseSettings(
            isEnabled: true,
            style: .chalk,
            durationSeconds: 1.18,
            pulseWidth: 7.8,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseWidth, 7.8)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HowliteHintPulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.54,
            pulseWidth: 6.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: HowliteHintPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), HowliteHintPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HowliteHintPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, HowliteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseWidth, HowliteHintPulseSettings.minPulseWidth)
        XCTAssertEqual(loaded.opacity, HowliteHintPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, HowliteHintPulseSettings.minAllowedComboCount)
    }
}
