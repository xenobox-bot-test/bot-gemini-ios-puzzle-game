import XCTest
@testable import PuzzleGameCore

final class EmpressiteBoardTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: EmpressiteBoardTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "EmpressiteBoardTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = EmpressiteBoardTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), EmpressiteBoardTintSettings())

        let custom = EmpressiteBoardTintSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.4,
            tintRadius: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), EmpressiteBoardTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = EmpressiteBoardTintSettings(
            durationSeconds: .infinity,
            tintRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, EmpressiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tintRadius, EmpressiteBoardTintSettings.minTintRadius)
        XCTAssertEqual(extreme.tintRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, EmpressiteBoardTintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, EmpressiteBoardTintSettings.maxAllowedComboCount)

        let nanValues = EmpressiteBoardTintSettings(
            durationSeconds: .nan,
            tintRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, EmpressiteBoardTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tintRadius, EmpressiteBoardTintSettings.defaultTintRadius)
        XCTAssertEqual(nanValues.opacity, EmpressiteBoardTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, EmpressiteBoardTintSettings.minAllowedComboCount)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = EmpressiteBoardTintSettings(isEnabled: false, style: .rich)
        XCTAssertFalse(disabled.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = EmpressiteBoardTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = EmpressiteBoardTintSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedTint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tintRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = EmpressiteBoardTintSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.2,
            tintRadius: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tintRadius, 4.0)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = EmpressiteBoardTintSettings(
            isEnabled: true,
            style: .rich,
            durationSeconds: 0.68,
            tintRadius: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tintRadius, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tintRadius, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tintRadius, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tintRadius, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: EmpressiteBoardTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), EmpressiteBoardTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rich","durationSeconds":25,"tintRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: EmpressiteBoardTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rich)
        XCTAssertEqual(loaded.durationSeconds, EmpressiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tintRadius, EmpressiteBoardTintSettings.minTintRadius)
        XCTAssertEqual(loaded.opacity, EmpressiteBoardTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, EmpressiteBoardTintSettings.minAllowedComboCount)
    }
}
