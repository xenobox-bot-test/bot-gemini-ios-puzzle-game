import XCTest
@testable import PuzzleGameCore

final class NarsarsukiteComboSweepPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: NarsarsukiteComboSweepPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "NarsarsukiteComboSweepPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = NarsarsukiteComboSweepPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), NarsarsukiteComboSweepSettings())

        let custom = NarsarsukiteComboSweepSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.5,
            sweepWidth: 28.0,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), NarsarsukiteComboSweepSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = NarsarsukiteComboSweepSettings(
            durationSeconds: .infinity,
            sweepWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, NarsarsukiteComboSweepSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sweepWidth, NarsarsukiteComboSweepSettings.minSweepWidth)
        XCTAssertEqual(extreme.sweepWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, NarsarsukiteComboSweepSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, NarsarsukiteComboSweepSettings.maxAllowedComboCount)

        let nanValues = NarsarsukiteComboSweepSettings(
            durationSeconds: .nan,
            sweepWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, NarsarsukiteComboSweepSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sweepWidth, NarsarsukiteComboSweepSettings.defaultSweepWidth)
        XCTAssertEqual(nanValues.opacity, NarsarsukiteComboSweepSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, NarsarsukiteComboSweepSettings.minAllowedComboCount)
    }

    func testResolvedSweepWhenDisabledOffOrBelowThreshold() {
        let disabled = NarsarsukiteComboSweepSettings(isEnabled: false, style: .wave)
        XCTAssertFalse(disabled.resolvedSweep(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = NarsarsukiteComboSweepSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSweep(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = NarsarsukiteComboSweepSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedSweep(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sweepWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSweepAdaptsToReduceMotion() {
        let settings = NarsarsukiteComboSweepSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.4,
            sweepWidth: 22.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSweep(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sweepWidth, 22.0)
    }

    func testResolvedSweepHandlesNonFiniteAndNegativeZeroScale() {
        let settings = NarsarsukiteComboSweepSettings(
            isEnabled: true,
            style: .wave,
            durationSeconds: 0.72,
            sweepWidth: 16.0,
            opacity: 0.76,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSweep(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sweepWidth, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSweep(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sweepWidth, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSweep(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sweepWidth, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSweep(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sweepWidth, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: NarsarsukiteComboSweepPreferences.storageKey)
        XCTAssertEqual(preferences.load(), NarsarsukiteComboSweepSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wave","durationSeconds":25,"sweepWidth":0.5,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: NarsarsukiteComboSweepPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wave)
        XCTAssertEqual(loaded.durationSeconds, NarsarsukiteComboSweepSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sweepWidth, NarsarsukiteComboSweepSettings.minSweepWidth)
        XCTAssertEqual(loaded.opacity, NarsarsukiteComboSweepSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, NarsarsukiteComboSweepSettings.minAllowedComboCount)
    }
}
