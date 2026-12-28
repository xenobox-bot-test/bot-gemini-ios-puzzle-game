import XCTest
@testable import PuzzleGameCore

final class CarnalliteBoardMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CarnalliteBoardMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CarnalliteBoardMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CarnalliteBoardMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CarnalliteBoardMistSettings())

        let custom = CarnalliteBoardMistSettings(
            isEnabled: true,
            style: .dense,
            durationSeconds: 1.2,
            mistSpread: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CarnalliteBoardMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CarnalliteBoardMistSettings(
            durationSeconds: .infinity,
            mistSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CarnalliteBoardMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.mistSpread, CarnalliteBoardMistSettings.minMistSpread)
        XCTAssertEqual(extreme.mistSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, CarnalliteBoardMistSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CarnalliteBoardMistSettings.maxAllowedComboCount)

        let nanValues = CarnalliteBoardMistSettings(
            durationSeconds: .nan,
            mistSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CarnalliteBoardMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.mistSpread, CarnalliteBoardMistSettings.defaultMistSpread)
        XCTAssertEqual(nanValues.opacity, CarnalliteBoardMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CarnalliteBoardMistSettings.minAllowedComboCount)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = CarnalliteBoardMistSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CarnalliteBoardMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CarnalliteBoardMistSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedMist(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.mistSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = CarnalliteBoardMistSettings(
            isEnabled: true,
            style: .dense,
            durationSeconds: 1.15,
            mistSpread: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.mistSpread, 7.5)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CarnalliteBoardMistSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.58,
            mistSpread: 6.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.mistSpread, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.mistSpread, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.mistSpread, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.mistSpread, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CarnalliteBoardMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CarnalliteBoardMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":25,"mistSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CarnalliteBoardMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, CarnalliteBoardMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.mistSpread, CarnalliteBoardMistSettings.minMistSpread)
        XCTAssertEqual(loaded.opacity, CarnalliteBoardMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CarnalliteBoardMistSettings.minAllowedComboCount)
    }
}
