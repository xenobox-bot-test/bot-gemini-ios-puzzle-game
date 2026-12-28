import XCTest
@testable import PuzzleGameCore

final class CalciteScoreGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CalciteScoreGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CalciteScoreGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CalciteScoreGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CalciteScoreGlowSettings())

        let custom = CalciteScoreGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.35,
            glowRadius: 11.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CalciteScoreGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CalciteScoreGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CalciteScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, CalciteScoreGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, CalciteScoreGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CalciteScoreGlowSettings.maxAllowedComboCount)

        let nanValues = CalciteScoreGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CalciteScoreGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, CalciteScoreGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, CalciteScoreGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CalciteScoreGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = CalciteScoreGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CalciteScoreGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CalciteScoreGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = CalciteScoreGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.25,
            glowRadius: 9.0,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 9.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CalciteScoreGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.66,
            glowRadius: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CalciteScoreGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CalciteScoreGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CalciteScoreGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, CalciteScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, CalciteScoreGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, CalciteScoreGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CalciteScoreGlowSettings.minAllowedComboCount)
    }
}
