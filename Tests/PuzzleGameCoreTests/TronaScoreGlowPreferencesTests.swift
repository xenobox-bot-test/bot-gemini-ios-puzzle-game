import XCTest
@testable import PuzzleGameCore

final class TronaScoreGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TronaScoreGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TronaScoreGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TronaScoreGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TronaScoreGlowSettings())

        let custom = TronaScoreGlowSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 1.1,
            glowWidth: 8.6,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TronaScoreGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TronaScoreGlowSettings(
            durationSeconds: .infinity,
            glowWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, TronaScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowWidth, TronaScoreGlowSettings.minGlowWidth)
        XCTAssertEqual(extreme.glowWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, TronaScoreGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, TronaScoreGlowSettings.maxAllowedComboCount)

        let nanValues = TronaScoreGlowSettings(
            durationSeconds: .nan,
            glowWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, TronaScoreGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowWidth, TronaScoreGlowSettings.defaultGlowWidth)
        XCTAssertEqual(nanValues.opacity, TronaScoreGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, TronaScoreGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = TronaScoreGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TronaScoreGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TronaScoreGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = TronaScoreGlowSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 1.2,
            glowWidth: 7.4,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowWidth, 7.4)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TronaScoreGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.5,
            glowWidth: 5.4,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowWidth, 10.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowWidth, 2.7, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowWidth, 5.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowWidth, 2.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: TronaScoreGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), TronaScoreGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TronaScoreGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, TronaScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowWidth, TronaScoreGlowSettings.minGlowWidth)
        XCTAssertEqual(loaded.opacity, TronaScoreGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, TronaScoreGlowSettings.minAllowedComboCount)
    }
}
