import XCTest
@testable import PuzzleGameCore

final class MonaziteComboSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MonaziteComboSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MonaziteComboSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MonaziteComboSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MonaziteComboSheenSettings())

        let custom = MonaziteComboSheenSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.16,
            sheenRadius: 9.2,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MonaziteComboSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MonaziteComboSheenSettings(
            durationSeconds: .infinity,
            sheenRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MonaziteComboSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenRadius, MonaziteComboSheenSettings.minSheenRadius)
        XCTAssertEqual(extreme.sheenRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, MonaziteComboSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, MonaziteComboSheenSettings.maxAllowedComboCount)

        let nanValues = MonaziteComboSheenSettings(
            durationSeconds: .nan,
            sheenRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MonaziteComboSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenRadius, MonaziteComboSheenSettings.defaultSheenRadius)
        XCTAssertEqual(nanValues.opacity, MonaziteComboSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, MonaziteComboSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = MonaziteComboSheenSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MonaziteComboSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MonaziteComboSheenSettings(isEnabled: true, style: .warm, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = MonaziteComboSheenSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.2,
            sheenRadius: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .warm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenRadius, 8.2)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MonaziteComboSheenSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.56,
            sheenRadius: 6.4,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenRadius, 12.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenRadius, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenRadius, 6.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenRadius, 3.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MonaziteComboSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MonaziteComboSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":25,"sheenRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MonaziteComboSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, MonaziteComboSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenRadius, MonaziteComboSheenSettings.minSheenRadius)
        XCTAssertEqual(loaded.opacity, MonaziteComboSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, MonaziteComboSheenSettings.minAllowedComboCount)
    }
}
