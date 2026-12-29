import XCTest
@testable import PuzzleGameCore

final class PsilomelaneBoardMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PsilomelaneBoardMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PsilomelaneBoardMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PsilomelaneBoardMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PsilomelaneBoardMistSettings())

        let custom = PsilomelaneBoardMistSettings(
            isEnabled: true,
            style: .graphite,
            durationSeconds: 1.02,
            mistRadius: 8.0,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PsilomelaneBoardMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PsilomelaneBoardMistSettings(
            durationSeconds: .infinity,
            mistRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PsilomelaneBoardMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.mistRadius, PsilomelaneBoardMistSettings.minMistRadius)
        XCTAssertEqual(extreme.mistRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, PsilomelaneBoardMistSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PsilomelaneBoardMistSettings.maxAllowedComboCount)

        let nanValues = PsilomelaneBoardMistSettings(
            durationSeconds: .nan,
            mistRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PsilomelaneBoardMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.mistRadius, PsilomelaneBoardMistSettings.defaultMistRadius)
        XCTAssertEqual(nanValues.opacity, PsilomelaneBoardMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PsilomelaneBoardMistSettings.minAllowedComboCount)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = PsilomelaneBoardMistSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PsilomelaneBoardMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PsilomelaneBoardMistSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedMist(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.mistRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = PsilomelaneBoardMistSettings(
            isEnabled: true,
            style: .graphite,
            durationSeconds: 1.06,
            mistRadius: 7.0,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.mistRadius, 7.0)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PsilomelaneBoardMistSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.48,
            mistRadius: 5.2,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.mistRadius, 10.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.mistRadius, 2.6, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.mistRadius, 5.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.mistRadius, 2.6, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PsilomelaneBoardMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PsilomelaneBoardMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":25,"mistRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PsilomelaneBoardMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, PsilomelaneBoardMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.mistRadius, PsilomelaneBoardMistSettings.minMistRadius)
        XCTAssertEqual(loaded.opacity, PsilomelaneBoardMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PsilomelaneBoardMistSettings.minAllowedComboCount)
    }
}
