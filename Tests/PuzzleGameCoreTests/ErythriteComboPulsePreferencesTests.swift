import XCTest
@testable import PuzzleGameCore

final class ErythriteComboPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ErythriteComboPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ErythriteComboPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ErythriteComboPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ErythriteComboPulseSettings())

        let custom = ErythriteComboPulseSettings(
            isEnabled: true,
            style: .rose,
            durationSeconds: 1.14,
            pulseSpread: 9.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ErythriteComboPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ErythriteComboPulseSettings(
            durationSeconds: .infinity,
            pulseSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ErythriteComboPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseSpread, ErythriteComboPulseSettings.minPulseSpread)
        XCTAssertEqual(extreme.pulseSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, ErythriteComboPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ErythriteComboPulseSettings.maxAllowedComboCount)

        let nanValues = ErythriteComboPulseSettings(
            durationSeconds: .nan,
            pulseSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ErythriteComboPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseSpread, ErythriteComboPulseSettings.defaultPulseSpread)
        XCTAssertEqual(nanValues.opacity, ErythriteComboPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ErythriteComboPulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = ErythriteComboPulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ErythriteComboPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ErythriteComboPulseSettings(isEnabled: true, style: .gentle, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = ErythriteComboPulseSettings(
            isEnabled: true,
            style: .rose,
            durationSeconds: 1.18,
            pulseSpread: 8.0,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseSpread, 8.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ErythriteComboPulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.54,
            pulseSpread: 6.4,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseSpread, 12.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseSpread, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseSpread, 6.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseSpread, 3.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ErythriteComboPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ErythriteComboPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ErythriteComboPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, ErythriteComboPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseSpread, ErythriteComboPulseSettings.minPulseSpread)
        XCTAssertEqual(loaded.opacity, ErythriteComboPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ErythriteComboPulseSettings.minAllowedComboCount)
    }
}
