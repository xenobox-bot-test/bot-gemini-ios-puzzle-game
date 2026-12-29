import XCTest
@testable import PuzzleGameCore

final class ArfvedsoniteHintPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ArfvedsoniteHintPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ArfvedsoniteHintPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ArfvedsoniteHintPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ArfvedsoniteHintPulseSettings())

        let custom = ArfvedsoniteHintPulseSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 1.32,
            pulseRadius: 9.4,
            opacity: 0.95,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ArfvedsoniteHintPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ArfvedsoniteHintPulseSettings(
            durationSeconds: .infinity,
            pulseRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ArfvedsoniteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseRadius, ArfvedsoniteHintPulseSettings.minPulseRadius)
        XCTAssertEqual(extreme.pulseRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, ArfvedsoniteHintPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ArfvedsoniteHintPulseSettings.maxAllowedComboCount)

        let nanValues = ArfvedsoniteHintPulseSettings(
            durationSeconds: .nan,
            pulseRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ArfvedsoniteHintPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseRadius, ArfvedsoniteHintPulseSettings.defaultPulseRadius)
        XCTAssertEqual(nanValues.opacity, ArfvedsoniteHintPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ArfvedsoniteHintPulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = ArfvedsoniteHintPulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ArfvedsoniteHintPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ArfvedsoniteHintPulseSettings(isEnabled: true, style: .gentle, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = ArfvedsoniteHintPulseSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 1.36,
            pulseRadius: 9.0,
            opacity: 0.93,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseRadius, 9.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ArfvedsoniteHintPulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.58,
            pulseRadius: 6.6,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseRadius, 13.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseRadius, 3.3, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseRadius, 6.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseRadius, 3.3, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ArfvedsoniteHintPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ArfvedsoniteHintPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ArfvedsoniteHintPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, ArfvedsoniteHintPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseRadius, ArfvedsoniteHintPulseSettings.minPulseRadius)
        XCTAssertEqual(loaded.opacity, ArfvedsoniteHintPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ArfvedsoniteHintPulseSettings.minAllowedComboCount)
    }
}
