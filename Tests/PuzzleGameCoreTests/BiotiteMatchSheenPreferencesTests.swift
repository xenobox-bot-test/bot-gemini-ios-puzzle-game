import XCTest
@testable import PuzzleGameCore

final class BiotiteMatchSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BiotiteMatchSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BiotiteMatchSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BiotiteMatchSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BiotiteMatchSheenSettings())

        let custom = BiotiteMatchSheenSettings(
            isEnabled: true,
            style: .mirror,
            durationSeconds: 1.35,
            sheenWidth: 10.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BiotiteMatchSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BiotiteMatchSheenSettings(
            durationSeconds: .infinity,
            sheenWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BiotiteMatchSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenWidth, BiotiteMatchSheenSettings.minSheenWidth)
        XCTAssertEqual(extreme.sheenWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, BiotiteMatchSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BiotiteMatchSheenSettings.maxAllowedComboCount)

        let nanValues = BiotiteMatchSheenSettings(
            durationSeconds: .nan,
            sheenWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BiotiteMatchSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenWidth, BiotiteMatchSheenSettings.defaultSheenWidth)
        XCTAssertEqual(nanValues.opacity, BiotiteMatchSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BiotiteMatchSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = BiotiteMatchSheenSettings(isEnabled: false, style: .gloss)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BiotiteMatchSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BiotiteMatchSheenSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = BiotiteMatchSheenSettings(
            isEnabled: true,
            style: .mirror,
            durationSeconds: 1.25,
            sheenWidth: 8.5,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenWidth, 8.5)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BiotiteMatchSheenSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 0.68,
            sheenWidth: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BiotiteMatchSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BiotiteMatchSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"gloss","durationSeconds":25,"sheenWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BiotiteMatchSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .gloss)
        XCTAssertEqual(loaded.durationSeconds, BiotiteMatchSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenWidth, BiotiteMatchSheenSettings.minSheenWidth)
        XCTAssertEqual(loaded.opacity, BiotiteMatchSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BiotiteMatchSheenSettings.minAllowedComboCount)
    }
}
