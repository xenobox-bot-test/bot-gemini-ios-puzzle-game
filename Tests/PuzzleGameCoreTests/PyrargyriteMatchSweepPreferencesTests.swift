import XCTest
@testable import PuzzleGameCore

final class PyrargyriteMatchSweepPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PyrargyriteMatchSweepPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PyrargyriteMatchSweepPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PyrargyriteMatchSweepPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PyrargyriteMatchSweepSettings())

        let custom = PyrargyriteMatchSweepSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.4,
            sweepWidth: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PyrargyriteMatchSweepSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PyrargyriteMatchSweepSettings(
            durationSeconds: .infinity,
            sweepWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PyrargyriteMatchSweepSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sweepWidth, PyrargyriteMatchSweepSettings.minSweepWidth)
        XCTAssertEqual(extreme.sweepWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, PyrargyriteMatchSweepSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PyrargyriteMatchSweepSettings.maxAllowedComboCount)

        let nanValues = PyrargyriteMatchSweepSettings(
            durationSeconds: .nan,
            sweepWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PyrargyriteMatchSweepSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sweepWidth, PyrargyriteMatchSweepSettings.defaultSweepWidth)
        XCTAssertEqual(nanValues.opacity, PyrargyriteMatchSweepSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PyrargyriteMatchSweepSettings.minAllowedComboCount)
    }

    func testResolvedSweepWhenDisabledOffOrBelowThreshold() {
        let disabled = PyrargyriteMatchSweepSettings(isEnabled: false, style: .brisk)
        XCTAssertFalse(disabled.resolvedSweep(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PyrargyriteMatchSweepSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSweep(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PyrargyriteMatchSweepSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedSweep(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sweepWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSweepAdaptsToReduceMotion() {
        let settings = PyrargyriteMatchSweepSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.2,
            sweepWidth: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSweep(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sweepWidth, 4.0)
    }

    func testResolvedSweepHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PyrargyriteMatchSweepSettings(
            isEnabled: true,
            style: .brisk,
            durationSeconds: 0.68,
            sweepWidth: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSweep(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sweepWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSweep(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sweepWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSweep(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sweepWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSweep(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sweepWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PyrargyriteMatchSweepPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PyrargyriteMatchSweepSettings())

        let outOfRange = #"{"isEnabled":true,"style":"brisk","durationSeconds":25,"sweepWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PyrargyriteMatchSweepPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .brisk)
        XCTAssertEqual(loaded.durationSeconds, PyrargyriteMatchSweepSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sweepWidth, PyrargyriteMatchSweepSettings.minSweepWidth)
        XCTAssertEqual(loaded.opacity, PyrargyriteMatchSweepSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PyrargyriteMatchSweepSettings.minAllowedComboCount)
    }
}
