import XCTest
@testable import PuzzleGameCore

final class TennantiteStreakArcPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TennantiteStreakArcPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TennantiteStreakArcPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TennantiteStreakArcPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TennantiteStreakArcSettings())

        let custom = TennantiteStreakArcSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 1.4,
            arcSpan: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TennantiteStreakArcSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TennantiteStreakArcSettings(
            durationSeconds: .infinity,
            arcSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, TennantiteStreakArcSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.arcSpan, TennantiteStreakArcSettings.minArcSpan)
        XCTAssertEqual(extreme.arcSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, TennantiteStreakArcSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, TennantiteStreakArcSettings.maxAllowedComboCount)

        let nanValues = TennantiteStreakArcSettings(
            durationSeconds: .nan,
            arcSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, TennantiteStreakArcSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.arcSpan, TennantiteStreakArcSettings.defaultArcSpan)
        XCTAssertEqual(nanValues.opacity, TennantiteStreakArcSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, TennantiteStreakArcSettings.minAllowedComboCount)
    }

    func testResolvedArcWhenDisabledOffOrBelowThreshold() {
        let disabled = TennantiteStreakArcSettings(isEnabled: false, style: .curved)
        XCTAssertFalse(disabled.resolvedArc(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TennantiteStreakArcSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedArc(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TennantiteStreakArcSettings(isEnabled: true, style: .shallow, minComboCount: 4)
        let belowPlan = settings.resolvedArc(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.arcSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedArcAdaptsToReduceMotion() {
        let settings = TennantiteStreakArcSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 1.2,
            arcSpan: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedArc(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .shallow)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.arcSpan, 4.0)
    }

    func testResolvedArcHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TennantiteStreakArcSettings(
            isEnabled: true,
            style: .curved,
            durationSeconds: 0.68,
            arcSpan: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.arcSpan, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.arcSpan, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.arcSpan, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.arcSpan, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: TennantiteStreakArcPreferences.storageKey)
        XCTAssertEqual(preferences.load(), TennantiteStreakArcSettings())

        let outOfRange = #"{"isEnabled":true,"style":"curved","durationSeconds":25,"arcSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TennantiteStreakArcPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .curved)
        XCTAssertEqual(loaded.durationSeconds, TennantiteStreakArcSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.arcSpan, TennantiteStreakArcSettings.minArcSpan)
        XCTAssertEqual(loaded.opacity, TennantiteStreakArcSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, TennantiteStreakArcSettings.minAllowedComboCount)
    }
}
