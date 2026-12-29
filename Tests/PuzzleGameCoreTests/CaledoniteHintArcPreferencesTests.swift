import XCTest
@testable import PuzzleGameCore

final class CaledoniteHintArcPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CaledoniteHintArcPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CaledoniteHintArcPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CaledoniteHintArcPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CaledoniteHintArcSettings())

        let custom = CaledoniteHintArcSettings(
            isEnabled: true,
            style: .teal,
            durationSeconds: 1.32,
            arcWidth: 7.4,
            opacity: 0.95,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CaledoniteHintArcSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CaledoniteHintArcSettings(
            durationSeconds: .infinity,
            arcWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CaledoniteHintArcSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.arcWidth, CaledoniteHintArcSettings.minArcWidth)
        XCTAssertEqual(extreme.arcWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, CaledoniteHintArcSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CaledoniteHintArcSettings.maxAllowedComboCount)

        let nanValues = CaledoniteHintArcSettings(
            durationSeconds: .nan,
            arcWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CaledoniteHintArcSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.arcWidth, CaledoniteHintArcSettings.defaultArcWidth)
        XCTAssertEqual(nanValues.opacity, CaledoniteHintArcSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CaledoniteHintArcSettings.minAllowedComboCount)
    }

    func testResolvedArcWhenDisabledOffOrBelowThreshold() {
        let disabled = CaledoniteHintArcSettings(isEnabled: false, style: .arc)
        XCTAssertFalse(disabled.resolvedArc(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CaledoniteHintArcSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedArc(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CaledoniteHintArcSettings(isEnabled: true, style: .fine, minComboCount: 4)
        let belowPlan = settings.resolvedArc(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.arcWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedArcAdaptsToReduceMotion() {
        let settings = CaledoniteHintArcSettings(
            isEnabled: true,
            style: .teal,
            durationSeconds: 1.4,
            arcWidth: 6.8,
            opacity: 0.93,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedArc(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .fine)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.arcWidth, 6.8)
    }

    func testResolvedArcHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CaledoniteHintArcSettings(
            isEnabled: true,
            style: .arc,
            durationSeconds: 0.57,
            arcWidth: 5.6,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.arcWidth, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.arcWidth, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.arcWidth, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedArc(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.arcWidth, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CaledoniteHintArcPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CaledoniteHintArcSettings())

        let outOfRange = #"{"isEnabled":true,"style":"arc","durationSeconds":25,"arcWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CaledoniteHintArcPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .arc)
        XCTAssertEqual(loaded.durationSeconds, CaledoniteHintArcSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.arcWidth, CaledoniteHintArcSettings.minArcWidth)
        XCTAssertEqual(loaded.opacity, CaledoniteHintArcSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CaledoniteHintArcSettings.minAllowedComboCount)
    }
}
