import XCTest
@testable import PuzzleGameCore

final class XanthoconiteMatchSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: XanthoconiteMatchSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "XanthoconiteMatchSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = XanthoconiteMatchSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), XanthoconiteMatchSparkSettings())

        let custom = XanthoconiteMatchSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.25,
            sparkReach: 12.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), XanthoconiteMatchSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = XanthoconiteMatchSparkSettings(
            durationSeconds: .infinity,
            sparkReach: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, XanthoconiteMatchSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sparkReach, XanthoconiteMatchSparkSettings.minSparkReach)
        XCTAssertEqual(extreme.sparkReach.sign, .plus)
        XCTAssertEqual(extreme.opacity, XanthoconiteMatchSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, XanthoconiteMatchSparkSettings.maxAllowedComboCount)

        let nanValues = XanthoconiteMatchSparkSettings(
            durationSeconds: .nan,
            sparkReach: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, XanthoconiteMatchSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sparkReach, XanthoconiteMatchSparkSettings.defaultSparkReach)
        XCTAssertEqual(nanValues.opacity, XanthoconiteMatchSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, XanthoconiteMatchSparkSettings.minAllowedComboCount)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = XanthoconiteMatchSparkSettings(isEnabled: false, style: .flicker)
        XCTAssertFalse(disabled.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = XanthoconiteMatchSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = XanthoconiteMatchSparkSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedSpark(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sparkReach.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = XanthoconiteMatchSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.3,
            sparkReach: 10.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sparkReach, 10.5)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = XanthoconiteMatchSparkSettings(
            isEnabled: true,
            style: .flicker,
            durationSeconds: 0.68,
            sparkReach: 10.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sparkReach, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sparkReach, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sparkReach, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sparkReach, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: XanthoconiteMatchSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), XanthoconiteMatchSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flicker","durationSeconds":25,"sparkReach":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: XanthoconiteMatchSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flicker)
        XCTAssertEqual(loaded.durationSeconds, XanthoconiteMatchSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sparkReach, XanthoconiteMatchSparkSettings.minSparkReach)
        XCTAssertEqual(loaded.opacity, XanthoconiteMatchSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, XanthoconiteMatchSparkSettings.minAllowedComboCount)
    }
}
