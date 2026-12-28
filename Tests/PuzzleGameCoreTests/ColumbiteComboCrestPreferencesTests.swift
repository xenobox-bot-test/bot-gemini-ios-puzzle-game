import XCTest
@testable import PuzzleGameCore

final class ColumbiteComboCrestPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ColumbiteComboCrestPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ColumbiteComboCrestPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ColumbiteComboCrestPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ColumbiteComboCrestSettings())

        let custom = ColumbiteComboCrestSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.18,
            crestSpread: 9.2,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ColumbiteComboCrestSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ColumbiteComboCrestSettings(
            durationSeconds: .infinity,
            crestSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ColumbiteComboCrestSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.crestSpread, ColumbiteComboCrestSettings.minCrestSpread)
        XCTAssertEqual(extreme.crestSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, ColumbiteComboCrestSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ColumbiteComboCrestSettings.maxAllowedComboCount)

        let nanValues = ColumbiteComboCrestSettings(
            durationSeconds: .nan,
            crestSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ColumbiteComboCrestSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.crestSpread, ColumbiteComboCrestSettings.defaultCrestSpread)
        XCTAssertEqual(nanValues.opacity, ColumbiteComboCrestSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ColumbiteComboCrestSettings.minAllowedComboCount)
    }

    func testResolvedCrestWhenDisabledOffOrBelowThreshold() {
        let disabled = ColumbiteComboCrestSettings(isEnabled: false, style: .crest)
        XCTAssertFalse(disabled.resolvedCrest(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ColumbiteComboCrestSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedCrest(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ColumbiteComboCrestSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedCrest(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.crestSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedCrestAdaptsToReduceMotion() {
        let settings = ColumbiteComboCrestSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.2,
            crestSpread: 8.0,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedCrest(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.crestSpread, 8.0)
    }

    func testResolvedCrestHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ColumbiteComboCrestSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 0.56,
            crestSpread: 6.4,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedCrest(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.crestSpread, 12.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedCrest(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.crestSpread, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedCrest(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.crestSpread, 6.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedCrest(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.crestSpread, 3.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ColumbiteComboCrestPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ColumbiteComboCrestSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crest","durationSeconds":25,"crestSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ColumbiteComboCrestPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crest)
        XCTAssertEqual(loaded.durationSeconds, ColumbiteComboCrestSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.crestSpread, ColumbiteComboCrestSettings.minCrestSpread)
        XCTAssertEqual(loaded.opacity, ColumbiteComboCrestSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ColumbiteComboCrestSettings.minAllowedComboCount)
    }
}
