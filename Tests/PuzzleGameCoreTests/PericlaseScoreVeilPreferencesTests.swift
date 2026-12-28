import XCTest
@testable import PuzzleGameCore

final class PericlaseScoreVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PericlaseScoreVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PericlaseScoreVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PericlaseScoreVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PericlaseScoreVeilSettings())

        let custom = PericlaseScoreVeilSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.08,
            veilDepth: 8.6,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PericlaseScoreVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PericlaseScoreVeilSettings(
            durationSeconds: .infinity,
            veilDepth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PericlaseScoreVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilDepth, PericlaseScoreVeilSettings.minVeilDepth)
        XCTAssertEqual(extreme.veilDepth.sign, .plus)
        XCTAssertEqual(extreme.opacity, PericlaseScoreVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PericlaseScoreVeilSettings.maxAllowedComboCount)

        let nanValues = PericlaseScoreVeilSettings(
            durationSeconds: .nan,
            veilDepth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PericlaseScoreVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilDepth, PericlaseScoreVeilSettings.defaultVeilDepth)
        XCTAssertEqual(nanValues.opacity, PericlaseScoreVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PericlaseScoreVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = PericlaseScoreVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PericlaseScoreVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PericlaseScoreVeilSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilDepth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = PericlaseScoreVeilSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.12,
            veilDepth: 7.4,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilDepth, 7.4)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PericlaseScoreVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.52,
            veilDepth: 5.6,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilDepth, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilDepth, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilDepth, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilDepth, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PericlaseScoreVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PericlaseScoreVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilDepth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PericlaseScoreVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, PericlaseScoreVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilDepth, PericlaseScoreVeilSettings.minVeilDepth)
        XCTAssertEqual(loaded.opacity, PericlaseScoreVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PericlaseScoreVeilSettings.minAllowedComboCount)
    }
}
