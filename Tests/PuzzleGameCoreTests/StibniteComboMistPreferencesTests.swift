import XCTest
@testable import PuzzleGameCore

final class StibniteComboMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: StibniteComboMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "StibniteComboMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = StibniteComboMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), StibniteComboMistSettings())

        let custom = StibniteComboMistSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 1.14,
            mistRadius: 9.0,
            opacity: 0.91,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), StibniteComboMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = StibniteComboMistSettings(
            durationSeconds: .infinity,
            mistRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, StibniteComboMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.mistRadius, StibniteComboMistSettings.minMistRadius)
        XCTAssertEqual(extreme.mistRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, StibniteComboMistSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, StibniteComboMistSettings.maxAllowedComboCount)

        let nanValues = StibniteComboMistSettings(
            durationSeconds: .nan,
            mistRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, StibniteComboMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.mistRadius, StibniteComboMistSettings.defaultMistRadius)
        XCTAssertEqual(nanValues.opacity, StibniteComboMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, StibniteComboMistSettings.minAllowedComboCount)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = StibniteComboMistSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = StibniteComboMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = StibniteComboMistSettings(isEnabled: true, style: .haze, minComboCount: 4)
        let belowPlan = settings.resolvedMist(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.mistRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = StibniteComboMistSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 1.2,
            mistRadius: 7.8,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .haze)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.mistRadius, 7.8)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = StibniteComboMistSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.54,
            mistRadius: 6.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.mistRadius, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.mistRadius, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.mistRadius, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.mistRadius, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: StibniteComboMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), StibniteComboMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":25,"mistRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: StibniteComboMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, StibniteComboMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.mistRadius, StibniteComboMistSettings.minMistRadius)
        XCTAssertEqual(loaded.opacity, StibniteComboMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, StibniteComboMistSettings.minAllowedComboCount)
    }
}
