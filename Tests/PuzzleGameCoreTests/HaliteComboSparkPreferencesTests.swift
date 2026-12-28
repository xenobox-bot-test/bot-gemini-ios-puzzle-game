import XCTest
@testable import PuzzleGameCore

final class HaliteComboSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HaliteComboSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HaliteComboSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HaliteComboSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HaliteComboSparkSettings())

        let custom = HaliteComboSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.72,
            sparkRadius: 28.0,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HaliteComboSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HaliteComboSparkSettings(
            durationSeconds: .infinity,
            sparkRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, HaliteComboSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sparkRadius, HaliteComboSparkSettings.minSparkRadius)
        XCTAssertEqual(extreme.sparkRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, HaliteComboSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, HaliteComboSparkSettings.maxAllowedComboCount)

        let nanValues = HaliteComboSparkSettings(
            durationSeconds: .nan,
            sparkRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HaliteComboSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sparkRadius, HaliteComboSparkSettings.defaultSparkRadius)
        XCTAssertEqual(nanValues.opacity, HaliteComboSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, HaliteComboSparkSettings.minAllowedComboCount)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = HaliteComboSparkSettings(isEnabled: false, style: .spark)
        XCTAssertFalse(disabled.resolvedSpark(comboCount: 3, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HaliteComboSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(comboCount: 3, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HaliteComboSparkSettings(isEnabled: true, style: .glint, minComboCount: 5)
        let belowPlan = settings.resolvedSpark(comboCount: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sparkRadius.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = HaliteComboSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.75,
            sparkRadius: 20.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(comboCount: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .glint)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sparkRadius, 20.0, accuracy: 0.001)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HaliteComboSparkSettings(
            isEnabled: true,
            style: .spark,
            durationSeconds: 0.42,
            sparkRadius: 16.0,
            opacity: 0.84,
            minComboCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(comboCount: 3, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sparkRadius, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(comboCount: 3, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sparkRadius, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(comboCount: 3, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sparkRadius, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(comboCount: 3, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sparkRadius, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid".utf8), forKey: HaliteComboSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HaliteComboSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"spark","durationSeconds":30,"sparkRadius":-8,"opacity":3,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HaliteComboSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .spark)
        XCTAssertEqual(loaded.durationSeconds, HaliteComboSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sparkRadius, HaliteComboSparkSettings.minSparkRadius)
        XCTAssertEqual(loaded.opacity, HaliteComboSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, HaliteComboSparkSettings.minAllowedComboCount)
    }
}
