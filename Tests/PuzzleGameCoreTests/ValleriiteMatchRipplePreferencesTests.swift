import XCTest
@testable import PuzzleGameCore

final class ValleriiteMatchRipplePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ValleriiteMatchRipplePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ValleriiteMatchRipplePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ValleriiteMatchRipplePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ValleriiteMatchRippleSettings())

        let custom = ValleriiteMatchRippleSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.2,
            rippleRadius: 11.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ValleriiteMatchRippleSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ValleriiteMatchRippleSettings(
            durationSeconds: .infinity,
            rippleRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ValleriiteMatchRippleSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rippleRadius, ValleriiteMatchRippleSettings.minRippleRadius)
        XCTAssertEqual(extreme.rippleRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, ValleriiteMatchRippleSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ValleriiteMatchRippleSettings.maxAllowedComboCount)

        let nanValues = ValleriiteMatchRippleSettings(
            durationSeconds: .nan,
            rippleRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ValleriiteMatchRippleSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rippleRadius, ValleriiteMatchRippleSettings.defaultRippleRadius)
        XCTAssertEqual(nanValues.opacity, ValleriiteMatchRippleSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ValleriiteMatchRippleSettings.minAllowedComboCount)
    }

    func testResolvedRippleWhenDisabledOffOrBelowThreshold() {
        let disabled = ValleriiteMatchRippleSettings(isEnabled: false, style: .wave)
        XCTAssertFalse(disabled.resolvedRipple(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ValleriiteMatchRippleSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRipple(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ValleriiteMatchRippleSettings(isEnabled: true, style: .gentle, minComboCount: 4)
        let belowPlan = settings.resolvedRipple(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rippleRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRippleAdaptsToReduceMotion() {
        let settings = ValleriiteMatchRippleSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.3,
            rippleRadius: 10.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRipple(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rippleRadius, 10.0)
    }

    func testResolvedRippleHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ValleriiteMatchRippleSettings(
            isEnabled: true,
            style: .wave,
            durationSeconds: 0.66,
            rippleRadius: 10.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRipple(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rippleRadius, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRipple(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rippleRadius, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRipple(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rippleRadius, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRipple(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rippleRadius, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ValleriiteMatchRipplePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ValleriiteMatchRippleSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wave","durationSeconds":25,"rippleRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ValleriiteMatchRipplePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wave)
        XCTAssertEqual(loaded.durationSeconds, ValleriiteMatchRippleSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rippleRadius, ValleriiteMatchRippleSettings.minRippleRadius)
        XCTAssertEqual(loaded.opacity, ValleriiteMatchRippleSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ValleriiteMatchRippleSettings.minAllowedComboCount)
    }
}
