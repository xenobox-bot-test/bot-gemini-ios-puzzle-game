import XCTest
@testable import PuzzleGameCore

final class CalaveriteTileSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CalaveriteTileSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CalaveriteTileSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CalaveriteTileSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CalaveriteTileSparkSettings())

        let custom = CalaveriteTileSparkSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 1.4,
            sparkSpread: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CalaveriteTileSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CalaveriteTileSparkSettings(
            durationSeconds: .infinity,
            sparkSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CalaveriteTileSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sparkSpread, CalaveriteTileSparkSettings.minSparkSpread)
        XCTAssertEqual(extreme.sparkSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, CalaveriteTileSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CalaveriteTileSparkSettings.maxAllowedComboCount)

        let nanValues = CalaveriteTileSparkSettings(
            durationSeconds: .nan,
            sparkSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CalaveriteTileSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sparkSpread, CalaveriteTileSparkSettings.defaultSparkSpread)
        XCTAssertEqual(nanValues.opacity, CalaveriteTileSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CalaveriteTileSparkSettings.minAllowedComboCount)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = CalaveriteTileSparkSettings(isEnabled: false, style: .bright)
        XCTAssertFalse(disabled.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CalaveriteTileSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CalaveriteTileSparkSettings(isEnabled: true, style: .tiny, minComboCount: 4)
        let belowPlan = settings.resolvedSpark(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sparkSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = CalaveriteTileSparkSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 1.2,
            sparkSpread: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .tiny)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sparkSpread, 4.0)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CalaveriteTileSparkSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 0.68,
            sparkSpread: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sparkSpread, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sparkSpread, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sparkSpread, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sparkSpread, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CalaveriteTileSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CalaveriteTileSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bright","durationSeconds":25,"sparkSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CalaveriteTileSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bright)
        XCTAssertEqual(loaded.durationSeconds, CalaveriteTileSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sparkSpread, CalaveriteTileSparkSettings.minSparkSpread)
        XCTAssertEqual(loaded.opacity, CalaveriteTileSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CalaveriteTileSparkSettings.minAllowedComboCount)
    }
}
