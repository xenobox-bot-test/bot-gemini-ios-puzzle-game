import XCTest
@testable import PuzzleGameCore

final class ScheeliteBoardPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ScheeliteBoardPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ScheeliteBoardPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ScheeliteBoardPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ScheeliteBoardPulseSettings())

        let custom = ScheeliteBoardPulseSettings(
            isEnabled: true,
            style: .gold,
            durationSeconds: 1.14,
            pulseSpread: 8.6,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ScheeliteBoardPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ScheeliteBoardPulseSettings(
            durationSeconds: .infinity,
            pulseSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ScheeliteBoardPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseSpread, ScheeliteBoardPulseSettings.minPulseSpread)
        XCTAssertEqual(extreme.pulseSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, ScheeliteBoardPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ScheeliteBoardPulseSettings.maxAllowedComboCount)

        let nanValues = ScheeliteBoardPulseSettings(
            durationSeconds: .nan,
            pulseSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ScheeliteBoardPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseSpread, ScheeliteBoardPulseSettings.defaultPulseSpread)
        XCTAssertEqual(nanValues.opacity, ScheeliteBoardPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ScheeliteBoardPulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = ScheeliteBoardPulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ScheeliteBoardPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ScheeliteBoardPulseSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = ScheeliteBoardPulseSettings(
            isEnabled: true,
            style: .gold,
            durationSeconds: 1.2,
            pulseSpread: 7.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseSpread, 7.4)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ScheeliteBoardPulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.52,
            pulseSpread: 5.4,
            opacity: 0.85,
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
        defaults.set(Data("corrupt".utf8), forKey: ScheeliteBoardPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ScheeliteBoardPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ScheeliteBoardPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, ScheeliteBoardPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseSpread, ScheeliteBoardPulseSettings.minPulseSpread)
        XCTAssertEqual(loaded.opacity, ScheeliteBoardPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ScheeliteBoardPulseSettings.minAllowedComboCount)
    }
}
