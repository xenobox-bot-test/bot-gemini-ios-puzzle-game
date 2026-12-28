import XCTest
@testable import PuzzleGameCore

final class AltaiteBoardPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AltaiteBoardPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AltaiteBoardPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AltaiteBoardPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AltaiteBoardPulseSettings())

        let custom = AltaiteBoardPulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.15,
            pulseRadius: 11.0,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AltaiteBoardPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AltaiteBoardPulseSettings(
            durationSeconds: .infinity,
            pulseRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AltaiteBoardPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseRadius, AltaiteBoardPulseSettings.minPulseRadius)
        XCTAssertEqual(extreme.pulseRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, AltaiteBoardPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AltaiteBoardPulseSettings.maxAllowedComboCount)

        let nanValues = AltaiteBoardPulseSettings(
            durationSeconds: .nan,
            pulseRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AltaiteBoardPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseRadius, AltaiteBoardPulseSettings.defaultPulseRadius)
        XCTAssertEqual(nanValues.opacity, AltaiteBoardPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AltaiteBoardPulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = AltaiteBoardPulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AltaiteBoardPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AltaiteBoardPulseSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = AltaiteBoardPulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.2,
            pulseRadius: 9.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseRadius, 9.5)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AltaiteBoardPulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.58,
            pulseRadius: 8.0,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseRadius, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseRadius, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseRadius, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseRadius, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AltaiteBoardPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), AltaiteBoardPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AltaiteBoardPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, AltaiteBoardPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseRadius, AltaiteBoardPulseSettings.minPulseRadius)
        XCTAssertEqual(loaded.opacity, AltaiteBoardPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AltaiteBoardPulseSettings.minAllowedComboCount)
    }
}
