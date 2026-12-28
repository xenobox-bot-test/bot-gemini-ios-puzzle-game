import XCTest
@testable import PuzzleGameCore

final class CassiteriteHintArcPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CassiteriteHintArcPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CassiteriteHintArcPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CassiteriteHintArcPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CassiteriteHintArcSettings())

        let custom = CassiteriteHintArcSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.05,
            arcSpan: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CassiteriteHintArcSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CassiteriteHintArcSettings(
            durationSeconds: .infinity,
            arcSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CassiteriteHintArcSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.arcSpan, CassiteriteHintArcSettings.minArcSpan)
        XCTAssertEqual(extreme.arcSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, CassiteriteHintArcSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CassiteriteHintArcSettings.maxAllowedComboCount)

        let nanValues = CassiteriteHintArcSettings(
            durationSeconds: .nan,
            arcSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CassiteriteHintArcSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.arcSpan, CassiteriteHintArcSettings.defaultArcSpan)
        XCTAssertEqual(nanValues.opacity, CassiteriteHintArcSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CassiteriteHintArcSettings.minAllowedComboCount)
    }

    func testResolvedArcWhenDisabledOffOrBelowThreshold() {
        let disabled = CassiteriteHintArcSettings(isEnabled: false, style: .arc)
        XCTAssertFalse(disabled.resolvedArc(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CassiteriteHintArcSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedArc(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CassiteriteHintArcSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedArc(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.arcSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedArcAdaptsToReduceMotion() {
        let settings = CassiteriteHintArcSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.1,
            arcSpan: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedArc(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.arcSpan, 7.5)
    }

    func testResolvedArcHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CassiteriteHintArcSettings(
            isEnabled: true,
            style: .arc,
            durationSeconds: 0.52,
            arcSpan: 6.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.arcSpan, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.arcSpan, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.arcSpan, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.arcSpan, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CassiteriteHintArcPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CassiteriteHintArcSettings())

        let outOfRange = #"{"isEnabled":true,"style":"arc","durationSeconds":25,"arcSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CassiteriteHintArcPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .arc)
        XCTAssertEqual(loaded.durationSeconds, CassiteriteHintArcSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.arcSpan, CassiteriteHintArcSettings.minArcSpan)
        XCTAssertEqual(loaded.opacity, CassiteriteHintArcSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CassiteriteHintArcSettings.minAllowedComboCount)
    }
}
