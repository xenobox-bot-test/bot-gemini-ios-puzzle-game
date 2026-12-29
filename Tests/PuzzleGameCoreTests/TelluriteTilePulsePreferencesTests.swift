import XCTest
@testable import PuzzleGameCore

final class TelluriteTilePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TelluriteTilePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TelluriteTilePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TelluriteTilePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TelluriteTilePulseSettings())

        let custom = TelluriteTilePulseSettings(
            isEnabled: true,
            style: .brass,
            durationSeconds: 1.18,
            pulseRadius: 9.2,
            opacity: 0.93,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TelluriteTilePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TelluriteTilePulseSettings(
            durationSeconds: .infinity,
            pulseRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, TelluriteTilePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseRadius, TelluriteTilePulseSettings.minPulseRadius)
        XCTAssertEqual(extreme.pulseRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, TelluriteTilePulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, TelluriteTilePulseSettings.maxAllowedComboCount)

        let nanValues = TelluriteTilePulseSettings(
            durationSeconds: .nan,
            pulseRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, TelluriteTilePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseRadius, TelluriteTilePulseSettings.defaultPulseRadius)
        XCTAssertEqual(nanValues.opacity, TelluriteTilePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, TelluriteTilePulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = TelluriteTilePulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TelluriteTilePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TelluriteTilePulseSettings(isEnabled: true, style: .gentle, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = TelluriteTilePulseSettings(
            isEnabled: true,
            style: .brass,
            durationSeconds: 1.2,
            pulseRadius: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseRadius, 8.2)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TelluriteTilePulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.56,
            pulseRadius: 6.2,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseRadius, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseRadius, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseRadius, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseRadius, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: TelluriteTilePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), TelluriteTilePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TelluriteTilePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, TelluriteTilePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseRadius, TelluriteTilePulseSettings.minPulseRadius)
        XCTAssertEqual(loaded.opacity, TelluriteTilePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, TelluriteTilePulseSettings.minAllowedComboCount)
    }
}
