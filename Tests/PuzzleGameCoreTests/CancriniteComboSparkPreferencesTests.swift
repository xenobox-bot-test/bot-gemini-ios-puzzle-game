import XCTest
@testable import PuzzleGameCore

final class CancriniteComboSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CancriniteComboSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CancriniteComboSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CancriniteComboSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CancriniteComboSparkSettings())

        let custom = CancriniteComboSparkSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.05,
            sparkSpan: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CancriniteComboSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CancriniteComboSparkSettings(
            durationSeconds: .infinity,
            sparkSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CancriniteComboSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sparkSpan, CancriniteComboSparkSettings.minSparkSpan)
        XCTAssertEqual(extreme.sparkSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, CancriniteComboSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CancriniteComboSparkSettings.maxAllowedComboCount)

        let nanValues = CancriniteComboSparkSettings(
            durationSeconds: .nan,
            sparkSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CancriniteComboSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sparkSpan, CancriniteComboSparkSettings.defaultSparkSpan)
        XCTAssertEqual(nanValues.opacity, CancriniteComboSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CancriniteComboSparkSettings.minAllowedComboCount)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = CancriniteComboSparkSettings(isEnabled: false, style: .spark)
        XCTAssertFalse(disabled.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CancriniteComboSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CancriniteComboSparkSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedSpark(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sparkSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = CancriniteComboSparkSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.1,
            sparkSpan: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sparkSpan, 7.5)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CancriniteComboSparkSettings(
            isEnabled: true,
            style: .spark,
            durationSeconds: 0.52,
            sparkSpan: 6.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sparkSpan, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sparkSpan, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sparkSpan, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sparkSpan, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CancriniteComboSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CancriniteComboSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"spark","durationSeconds":25,"sparkSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CancriniteComboSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .spark)
        XCTAssertEqual(loaded.durationSeconds, CancriniteComboSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sparkSpan, CancriniteComboSparkSettings.minSparkSpan)
        XCTAssertEqual(loaded.opacity, CancriniteComboSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CancriniteComboSparkSettings.minAllowedComboCount)
    }
}
