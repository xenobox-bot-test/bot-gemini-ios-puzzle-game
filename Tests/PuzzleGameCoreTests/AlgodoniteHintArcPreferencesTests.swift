import XCTest
@testable import PuzzleGameCore

final class AlgodoniteHintArcPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AlgodoniteHintArcPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AlgodoniteHintArcPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AlgodoniteHintArcPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AlgodoniteHintArcSettings())

        let custom = AlgodoniteHintArcSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.2,
            arcSpan: 12.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AlgodoniteHintArcSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AlgodoniteHintArcSettings(
            durationSeconds: .infinity,
            arcSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AlgodoniteHintArcSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.arcSpan, AlgodoniteHintArcSettings.minArcSpan)
        XCTAssertEqual(extreme.arcSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, AlgodoniteHintArcSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AlgodoniteHintArcSettings.maxAllowedComboCount)

        let nanValues = AlgodoniteHintArcSettings(
            durationSeconds: .nan,
            arcSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AlgodoniteHintArcSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.arcSpan, AlgodoniteHintArcSettings.defaultArcSpan)
        XCTAssertEqual(nanValues.opacity, AlgodoniteHintArcSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AlgodoniteHintArcSettings.minAllowedComboCount)
    }

    func testResolvedArcWhenDisabledOffOrBelowThreshold() {
        let disabled = AlgodoniteHintArcSettings(isEnabled: false, style: .arc)
        XCTAssertFalse(disabled.resolvedArc(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AlgodoniteHintArcSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedArc(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AlgodoniteHintArcSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedArc(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.arcSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedArcAdaptsToReduceMotion() {
        let settings = AlgodoniteHintArcSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.25,
            arcSpan: 11.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedArc(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.arcSpan, 11.0)
    }

    func testResolvedArcHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AlgodoniteHintArcSettings(
            isEnabled: true,
            style: .arc,
            durationSeconds: 0.62,
            arcSpan: 10.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.arcSpan, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.arcSpan, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.arcSpan, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.arcSpan, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AlgodoniteHintArcPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AlgodoniteHintArcSettings())

        let outOfRange = #"{"isEnabled":true,"style":"arc","durationSeconds":25,"arcSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AlgodoniteHintArcPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .arc)
        XCTAssertEqual(loaded.durationSeconds, AlgodoniteHintArcSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.arcSpan, AlgodoniteHintArcSettings.minArcSpan)
        XCTAssertEqual(loaded.opacity, AlgodoniteHintArcSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AlgodoniteHintArcSettings.minAllowedComboCount)
    }
}
