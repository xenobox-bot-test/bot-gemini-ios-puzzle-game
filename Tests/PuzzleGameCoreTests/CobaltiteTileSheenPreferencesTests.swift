import XCTest
@testable import PuzzleGameCore

final class CobaltiteTileSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CobaltiteTileSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CobaltiteTileSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CobaltiteTileSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CobaltiteTileSheenSettings())

        let custom = CobaltiteTileSheenSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.02,
            sheenWidth: 8.0,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CobaltiteTileSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CobaltiteTileSheenSettings(
            durationSeconds: .infinity,
            sheenWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CobaltiteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenWidth, CobaltiteTileSheenSettings.minSheenWidth)
        XCTAssertEqual(extreme.sheenWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, CobaltiteTileSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CobaltiteTileSheenSettings.maxAllowedComboCount)

        let nanValues = CobaltiteTileSheenSettings(
            durationSeconds: .nan,
            sheenWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CobaltiteTileSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenWidth, CobaltiteTileSheenSettings.defaultSheenWidth)
        XCTAssertEqual(nanValues.opacity, CobaltiteTileSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CobaltiteTileSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = CobaltiteTileSheenSettings(isEnabled: false, style: .gloss)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CobaltiteTileSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CobaltiteTileSheenSettings(isEnabled: true, style: .matte, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = CobaltiteTileSheenSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.08,
            sheenWidth: 7.2,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .matte)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenWidth, 7.2)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CobaltiteTileSheenSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 0.48,
            sheenWidth: 5.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenWidth, 10.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenWidth, 2.5, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenWidth, 5.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenWidth, 2.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CobaltiteTileSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CobaltiteTileSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"gloss","durationSeconds":25,"sheenWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CobaltiteTileSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .gloss)
        XCTAssertEqual(loaded.durationSeconds, CobaltiteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenWidth, CobaltiteTileSheenSettings.minSheenWidth)
        XCTAssertEqual(loaded.opacity, CobaltiteTileSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CobaltiteTileSheenSettings.minAllowedComboCount)
    }
}
