import XCTest
@testable import PuzzleGameCore

final class KerniteScoreMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KerniteScoreMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KerniteScoreMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KerniteScoreMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KerniteScoreMistSettings())

        let custom = KerniteScoreMistSettings(
            isEnabled: true,
            style: .ivory,
            durationSeconds: 1.08,
            mistSpread: 8.6,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KerniteScoreMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KerniteScoreMistSettings(
            durationSeconds: .infinity,
            mistSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, KerniteScoreMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.mistSpread, KerniteScoreMistSettings.minMistSpread)
        XCTAssertEqual(extreme.mistSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, KerniteScoreMistSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, KerniteScoreMistSettings.maxAllowedComboCount)

        let nanValues = KerniteScoreMistSettings(
            durationSeconds: .nan,
            mistSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, KerniteScoreMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.mistSpread, KerniteScoreMistSettings.defaultMistSpread)
        XCTAssertEqual(nanValues.opacity, KerniteScoreMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, KerniteScoreMistSettings.minAllowedComboCount)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = KerniteScoreMistSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KerniteScoreMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = KerniteScoreMistSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedMist(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.mistSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = KerniteScoreMistSettings(
            isEnabled: true,
            style: .ivory,
            durationSeconds: 1.12,
            mistSpread: 7.4,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.mistSpread, 7.4)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = KerniteScoreMistSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.52,
            mistSpread: 5.6,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.mistSpread, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.mistSpread, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.mistSpread, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.mistSpread, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: KerniteScoreMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), KerniteScoreMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":25,"mistSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KerniteScoreMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, KerniteScoreMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.mistSpread, KerniteScoreMistSettings.minMistSpread)
        XCTAssertEqual(loaded.opacity, KerniteScoreMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, KerniteScoreMistSettings.minAllowedComboCount)
    }
}
