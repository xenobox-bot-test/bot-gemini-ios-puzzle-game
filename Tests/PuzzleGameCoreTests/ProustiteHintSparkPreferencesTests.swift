import XCTest
@testable import PuzzleGameCore

final class ProustiteHintSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ProustiteHintSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ProustiteHintSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ProustiteHintSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ProustiteHintSparkSettings())

        let custom = ProustiteHintSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.4,
            sparkRadius: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ProustiteHintSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ProustiteHintSparkSettings(
            durationSeconds: .infinity,
            sparkRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ProustiteHintSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sparkRadius, ProustiteHintSparkSettings.minSparkRadius)
        XCTAssertEqual(extreme.sparkRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, ProustiteHintSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ProustiteHintSparkSettings.maxAllowedComboCount)

        let nanValues = ProustiteHintSparkSettings(
            durationSeconds: .nan,
            sparkRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ProustiteHintSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sparkRadius, ProustiteHintSparkSettings.defaultSparkRadius)
        XCTAssertEqual(nanValues.opacity, ProustiteHintSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ProustiteHintSparkSettings.minAllowedComboCount)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = ProustiteHintSparkSettings(isEnabled: false, style: .glint)
        XCTAssertFalse(disabled.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ProustiteHintSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ProustiteHintSparkSettings(isEnabled: true, style: .speck, minComboCount: 4)
        let belowPlan = settings.resolvedSpark(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sparkRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = ProustiteHintSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.2,
            sparkRadius: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .speck)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sparkRadius, 4.0)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ProustiteHintSparkSettings(
            isEnabled: true,
            style: .glint,
            durationSeconds: 0.68,
            sparkRadius: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sparkRadius, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sparkRadius, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sparkRadius, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sparkRadius, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ProustiteHintSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ProustiteHintSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glint","durationSeconds":25,"sparkRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ProustiteHintSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glint)
        XCTAssertEqual(loaded.durationSeconds, ProustiteHintSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sparkRadius, ProustiteHintSparkSettings.minSparkRadius)
        XCTAssertEqual(loaded.opacity, ProustiteHintSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ProustiteHintSparkSettings.minAllowedComboCount)
    }
}
