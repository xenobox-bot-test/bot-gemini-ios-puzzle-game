import XCTest
@testable import PuzzleGameCore

final class AlmandineTileSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AlmandineTileSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AlmandineTileSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AlmandineTileSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AlmandineTileSheenSettings())

        let custom = AlmandineTileSheenSettings(
            isEnabled: true,
            style: .ruby,
            durationSeconds: 1.18,
            sheenSpread: 9.4,
            opacity: 0.93,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AlmandineTileSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AlmandineTileSheenSettings(
            durationSeconds: .infinity,
            sheenSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AlmandineTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenSpread, AlmandineTileSheenSettings.minSheenSpread)
        XCTAssertEqual(extreme.sheenSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, AlmandineTileSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AlmandineTileSheenSettings.maxAllowedComboCount)

        let nanValues = AlmandineTileSheenSettings(
            durationSeconds: .nan,
            sheenSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AlmandineTileSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenSpread, AlmandineTileSheenSettings.defaultSheenSpread)
        XCTAssertEqual(nanValues.opacity, AlmandineTileSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AlmandineTileSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = AlmandineTileSheenSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AlmandineTileSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AlmandineTileSheenSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = AlmandineTileSheenSettings(
            isEnabled: true,
            style: .ruby,
            durationSeconds: 1.2,
            sheenSpread: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenSpread, 8.2)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AlmandineTileSheenSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.56,
            sheenSpread: 6.2,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenSpread, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenSpread, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenSpread, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenSpread, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AlmandineTileSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AlmandineTileSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":25,"sheenSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AlmandineTileSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, AlmandineTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenSpread, AlmandineTileSheenSettings.minSheenSpread)
        XCTAssertEqual(loaded.opacity, AlmandineTileSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AlmandineTileSheenSettings.minAllowedComboCount)
    }
}
