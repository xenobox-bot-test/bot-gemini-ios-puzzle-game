import XCTest
@testable import PuzzleGameCore

final class LinnaeiteScorePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LinnaeiteScorePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LinnaeiteScorePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LinnaeiteScorePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LinnaeiteScorePulseSettings())

        let custom = LinnaeiteScorePulseSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.4,
            pulseWidth: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LinnaeiteScorePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LinnaeiteScorePulseSettings(
            durationSeconds: .infinity,
            pulseWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, LinnaeiteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseWidth, LinnaeiteScorePulseSettings.minPulseWidth)
        XCTAssertEqual(extreme.pulseWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, LinnaeiteScorePulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, LinnaeiteScorePulseSettings.maxAllowedComboCount)

        let nanValues = LinnaeiteScorePulseSettings(
            durationSeconds: .nan,
            pulseWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, LinnaeiteScorePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseWidth, LinnaeiteScorePulseSettings.defaultPulseWidth)
        XCTAssertEqual(nanValues.opacity, LinnaeiteScorePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, LinnaeiteScorePulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = LinnaeiteScorePulseSettings(isEnabled: false, style: .vivid)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LinnaeiteScorePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LinnaeiteScorePulseSettings(isEnabled: true, style: .gentle, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = LinnaeiteScorePulseSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.2,
            pulseWidth: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseWidth, 4.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LinnaeiteScorePulseSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 0.68,
            pulseWidth: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: LinnaeiteScorePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), LinnaeiteScorePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"vivid","durationSeconds":25,"pulseWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LinnaeiteScorePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .vivid)
        XCTAssertEqual(loaded.durationSeconds, LinnaeiteScorePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseWidth, LinnaeiteScorePulseSettings.minPulseWidth)
        XCTAssertEqual(loaded.opacity, LinnaeiteScorePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, LinnaeiteScorePulseSettings.minAllowedComboCount)
    }
}
