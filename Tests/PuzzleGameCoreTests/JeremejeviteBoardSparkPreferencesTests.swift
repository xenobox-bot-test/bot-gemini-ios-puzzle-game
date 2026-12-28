import XCTest
@testable import PuzzleGameCore

final class JeremejeviteBoardSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: JeremejeviteBoardSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "JeremejeviteBoardSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = JeremejeviteBoardSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), JeremejeviteBoardSparkSettings())

        let custom = JeremejeviteBoardSparkSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.85,
            spreadPoints: 36.0,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), JeremejeviteBoardSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = JeremejeviteBoardSparkSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, JeremejeviteBoardSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, JeremejeviteBoardSparkSettings.minSpreadPoints)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, JeremejeviteBoardSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, JeremejeviteBoardSparkSettings.maxAllowedComboCount)

        let nanValues = JeremejeviteBoardSparkSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, JeremejeviteBoardSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, JeremejeviteBoardSparkSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, JeremejeviteBoardSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, JeremejeviteBoardSparkSettings.minAllowedComboCount)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = JeremejeviteBoardSparkSettings(isEnabled: false, style: .prism)
        XCTAssertFalse(disabled.resolvedSpark(comboCount: 5, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = JeremejeviteBoardSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(comboCount: 5, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = JeremejeviteBoardSparkSettings(isEnabled: true, style: .subtle, minComboCount: 6)
        let belowPlan = settings.resolvedSpark(comboCount: 3, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = JeremejeviteBoardSparkSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.72,
            spreadPoints: 24.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(comboCount: 4, spreadScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 0.0)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = JeremejeviteBoardSparkSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.46,
            spreadPoints: 20.0,
            opacity: 0.74,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(comboCount: 4, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadPoints, 40.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(comboCount: 4, spreadScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.spreadPoints, 20.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(comboCount: 4, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadPoints, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(comboCount: 4, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadPoints, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: JeremejeviteBoardSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), JeremejeviteBoardSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"prism","durationSeconds":99,"spreadPoints":-10,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: JeremejeviteBoardSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .prism)
        XCTAssertEqual(loaded.durationSeconds, JeremejeviteBoardSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, JeremejeviteBoardSparkSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, JeremejeviteBoardSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, JeremejeviteBoardSparkSettings.minAllowedComboCount)
    }
}
