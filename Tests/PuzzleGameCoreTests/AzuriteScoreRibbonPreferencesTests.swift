import XCTest
@testable import PuzzleGameCore

final class AzuriteScoreRibbonPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AzuriteScoreRibbonPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AzuriteScoreRibbonPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AzuriteScoreRibbonPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AzuriteScoreRibbonSettings())

        let custom = AzuriteScoreRibbonSettings(
            isEnabled: true,
            style: .grand,
            durationSeconds: 1.35,
            ribbonWidth: 10.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AzuriteScoreRibbonSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AzuriteScoreRibbonSettings(
            durationSeconds: .infinity,
            ribbonWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AzuriteScoreRibbonSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.ribbonWidth, AzuriteScoreRibbonSettings.minRibbonWidth)
        XCTAssertEqual(extreme.ribbonWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, AzuriteScoreRibbonSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AzuriteScoreRibbonSettings.maxAllowedComboCount)

        let nanValues = AzuriteScoreRibbonSettings(
            durationSeconds: .nan,
            ribbonWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AzuriteScoreRibbonSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.ribbonWidth, AzuriteScoreRibbonSettings.defaultRibbonWidth)
        XCTAssertEqual(nanValues.opacity, AzuriteScoreRibbonSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AzuriteScoreRibbonSettings.minAllowedComboCount)
    }

    func testResolvedRibbonWhenDisabledOffOrBelowThreshold() {
        let disabled = AzuriteScoreRibbonSettings(isEnabled: false, style: .ribbon)
        XCTAssertFalse(disabled.resolvedRibbon(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AzuriteScoreRibbonSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRibbon(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AzuriteScoreRibbonSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedRibbon(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.ribbonWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRibbonAdaptsToReduceMotion() {
        let settings = AzuriteScoreRibbonSettings(
            isEnabled: true,
            style: .grand,
            durationSeconds: 1.25,
            ribbonWidth: 8.5,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRibbon(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.ribbonWidth, 8.5)
    }

    func testResolvedRibbonHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AzuriteScoreRibbonSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 0.66,
            ribbonWidth: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRibbon(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.ribbonWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRibbon(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.ribbonWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRibbon(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.ribbonWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRibbon(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.ribbonWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AzuriteScoreRibbonPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AzuriteScoreRibbonSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ribbon","durationSeconds":25,"ribbonWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AzuriteScoreRibbonPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ribbon)
        XCTAssertEqual(loaded.durationSeconds, AzuriteScoreRibbonSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.ribbonWidth, AzuriteScoreRibbonSettings.minRibbonWidth)
        XCTAssertEqual(loaded.opacity, AzuriteScoreRibbonSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AzuriteScoreRibbonSettings.minAllowedComboCount)
    }
}
