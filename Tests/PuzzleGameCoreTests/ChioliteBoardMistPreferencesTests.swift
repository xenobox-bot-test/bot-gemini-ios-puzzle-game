import XCTest
@testable import PuzzleGameCore

final class ChioliteBoardMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChioliteBoardMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChioliteBoardMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChioliteBoardMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChioliteBoardMistSettings())

        let custom = ChioliteBoardMistSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.34,
            mistSpread: 9.0,
            opacity: 0.93,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChioliteBoardMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChioliteBoardMistSettings(
            durationSeconds: .infinity,
            mistSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ChioliteBoardMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.mistSpread, ChioliteBoardMistSettings.minMistSpread)
        XCTAssertEqual(extreme.mistSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChioliteBoardMistSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ChioliteBoardMistSettings.maxAllowedComboCount)

        let nanValues = ChioliteBoardMistSettings(
            durationSeconds: .nan,
            mistSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ChioliteBoardMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.mistSpread, ChioliteBoardMistSettings.defaultMistSpread)
        XCTAssertEqual(nanValues.opacity, ChioliteBoardMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ChioliteBoardMistSettings.minAllowedComboCount)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = ChioliteBoardMistSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChioliteBoardMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChioliteBoardMistSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedMist(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.mistSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = ChioliteBoardMistSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.4,
            mistSpread: 8.8,
            opacity: 0.91,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.mistSpread, 8.8)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChioliteBoardMistSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.58,
            mistSpread: 6.2,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.mistSpread, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.mistSpread, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.mistSpread, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.mistSpread, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ChioliteBoardMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChioliteBoardMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":25,"mistSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChioliteBoardMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, ChioliteBoardMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.mistSpread, ChioliteBoardMistSettings.minMistSpread)
        XCTAssertEqual(loaded.opacity, ChioliteBoardMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ChioliteBoardMistSettings.minAllowedComboCount)
    }
}
