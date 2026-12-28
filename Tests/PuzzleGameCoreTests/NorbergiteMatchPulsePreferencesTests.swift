import XCTest
@testable import PuzzleGameCore

final class NorbergiteMatchPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: NorbergiteMatchPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "NorbergiteMatchPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = NorbergiteMatchPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), NorbergiteMatchPulseSettings())

        let custom = NorbergiteMatchPulseSettings(
            isEnabled: true,
            style: .honey,
            durationSeconds: 1.06,
            pulseRadius: 8.2,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), NorbergiteMatchPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = NorbergiteMatchPulseSettings(
            durationSeconds: .infinity,
            pulseRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, NorbergiteMatchPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseRadius, NorbergiteMatchPulseSettings.minPulseRadius)
        XCTAssertEqual(extreme.pulseRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, NorbergiteMatchPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, NorbergiteMatchPulseSettings.maxAllowedComboCount)

        let nanValues = NorbergiteMatchPulseSettings(
            durationSeconds: .nan,
            pulseRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, NorbergiteMatchPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseRadius, NorbergiteMatchPulseSettings.defaultPulseRadius)
        XCTAssertEqual(nanValues.opacity, NorbergiteMatchPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, NorbergiteMatchPulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = NorbergiteMatchPulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = NorbergiteMatchPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = NorbergiteMatchPulseSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = NorbergiteMatchPulseSettings(
            isEnabled: true,
            style: .honey,
            durationSeconds: 1.1,
            pulseRadius: 7.2,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseRadius, 7.2)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = NorbergiteMatchPulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.50,
            pulseRadius: 5.6,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseRadius, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseRadius, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseRadius, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseRadius, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: NorbergiteMatchPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), NorbergiteMatchPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: NorbergiteMatchPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, NorbergiteMatchPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseRadius, NorbergiteMatchPulseSettings.minPulseRadius)
        XCTAssertEqual(loaded.opacity, NorbergiteMatchPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, NorbergiteMatchPulseSettings.minAllowedComboCount)
    }
}
