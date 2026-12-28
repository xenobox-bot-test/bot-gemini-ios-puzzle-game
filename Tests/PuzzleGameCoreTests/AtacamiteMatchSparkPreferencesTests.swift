import XCTest
@testable import PuzzleGameCore

final class AtacamiteMatchSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AtacamiteMatchSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AtacamiteMatchSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AtacamiteMatchSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AtacamiteMatchSparkSettings())

        let custom = AtacamiteMatchSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.3,
            sparkRadius: 10.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AtacamiteMatchSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AtacamiteMatchSparkSettings(
            durationSeconds: .infinity,
            sparkRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AtacamiteMatchSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sparkRadius, AtacamiteMatchSparkSettings.minSparkRadius)
        XCTAssertEqual(extreme.sparkRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, AtacamiteMatchSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AtacamiteMatchSparkSettings.maxAllowedComboCount)

        let nanValues = AtacamiteMatchSparkSettings(
            durationSeconds: .nan,
            sparkRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AtacamiteMatchSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sparkRadius, AtacamiteMatchSparkSettings.defaultSparkRadius)
        XCTAssertEqual(nanValues.opacity, AtacamiteMatchSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AtacamiteMatchSparkSettings.minAllowedComboCount)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = AtacamiteMatchSparkSettings(isEnabled: false, style: .spark)
        XCTAssertFalse(disabled.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AtacamiteMatchSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AtacamiteMatchSparkSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedSpark(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sparkRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = AtacamiteMatchSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.25,
            sparkRadius: 8.0,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sparkRadius, 8.0)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AtacamiteMatchSparkSettings(
            isEnabled: true,
            style: .spark,
            durationSeconds: 0.64,
            sparkRadius: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sparkRadius, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sparkRadius, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sparkRadius, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sparkRadius, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AtacamiteMatchSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AtacamiteMatchSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"spark","durationSeconds":25,"sparkRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AtacamiteMatchSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .spark)
        XCTAssertEqual(loaded.durationSeconds, AtacamiteMatchSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sparkRadius, AtacamiteMatchSparkSettings.minSparkRadius)
        XCTAssertEqual(loaded.opacity, AtacamiteMatchSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AtacamiteMatchSparkSettings.minAllowedComboCount)
    }
}
