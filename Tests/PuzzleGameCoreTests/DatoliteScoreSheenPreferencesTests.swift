import XCTest
@testable import PuzzleGameCore

final class DatoliteScoreSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: DatoliteScoreSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "DatoliteScoreSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = DatoliteScoreSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), DatoliteScoreSheenSettings())

        let custom = DatoliteScoreSheenSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 1.08,
            sheenSpread: 8.4,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), DatoliteScoreSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = DatoliteScoreSheenSettings(
            durationSeconds: .infinity,
            sheenSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, DatoliteScoreSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenSpread, DatoliteScoreSheenSettings.minSheenSpread)
        XCTAssertEqual(extreme.sheenSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, DatoliteScoreSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, DatoliteScoreSheenSettings.maxAllowedComboCount)

        let nanValues = DatoliteScoreSheenSettings(
            durationSeconds: .nan,
            sheenSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, DatoliteScoreSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenSpread, DatoliteScoreSheenSettings.defaultSheenSpread)
        XCTAssertEqual(nanValues.opacity, DatoliteScoreSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, DatoliteScoreSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = DatoliteScoreSheenSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = DatoliteScoreSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = DatoliteScoreSheenSettings(isEnabled: true, style: .matte, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = DatoliteScoreSheenSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 1.12,
            sheenSpread: 7.4,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .matte)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenSpread, 7.4)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = DatoliteScoreSheenSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.52,
            sheenSpread: 5.8,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenSpread, 11.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenSpread, 2.9, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenSpread, 5.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenSpread, 2.9, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: DatoliteScoreSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), DatoliteScoreSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":25,"sheenSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: DatoliteScoreSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, DatoliteScoreSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenSpread, DatoliteScoreSheenSettings.minSheenSpread)
        XCTAssertEqual(loaded.opacity, DatoliteScoreSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, DatoliteScoreSheenSettings.minAllowedComboCount)
    }
}
