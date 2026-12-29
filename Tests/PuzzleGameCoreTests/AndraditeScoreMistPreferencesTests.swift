import XCTest
@testable import PuzzleGameCore

final class AndraditeScoreMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AndraditeScoreMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AndraditeScoreMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AndraditeScoreMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AndraditeScoreMistSettings())

        let custom = AndraditeScoreMistSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 1.1,
            mistRadius: 8.6,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AndraditeScoreMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AndraditeScoreMistSettings(
            durationSeconds: .infinity,
            mistRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AndraditeScoreMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.mistRadius, AndraditeScoreMistSettings.minMistRadius)
        XCTAssertEqual(extreme.mistRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, AndraditeScoreMistSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AndraditeScoreMistSettings.maxAllowedComboCount)

        let nanValues = AndraditeScoreMistSettings(
            durationSeconds: .nan,
            mistRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AndraditeScoreMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.mistRadius, AndraditeScoreMistSettings.defaultMistRadius)
        XCTAssertEqual(nanValues.opacity, AndraditeScoreMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AndraditeScoreMistSettings.minAllowedComboCount)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = AndraditeScoreMistSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AndraditeScoreMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AndraditeScoreMistSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedMist(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.mistRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = AndraditeScoreMistSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 1.2,
            mistRadius: 7.4,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.mistRadius, 7.4)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AndraditeScoreMistSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.5,
            mistRadius: 5.4,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.mistRadius, 10.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.mistRadius, 2.7, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.mistRadius, 5.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.mistRadius, 2.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AndraditeScoreMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AndraditeScoreMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":25,"mistRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AndraditeScoreMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, AndraditeScoreMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.mistRadius, AndraditeScoreMistSettings.minMistRadius)
        XCTAssertEqual(loaded.opacity, AndraditeScoreMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AndraditeScoreMistSettings.minAllowedComboCount)
    }
}
