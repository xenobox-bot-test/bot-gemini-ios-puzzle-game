import XCTest
@testable import PuzzleGameCore

final class PolyhaliteScoreGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PolyhaliteScoreGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PolyhaliteScoreGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PolyhaliteScoreGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PolyhaliteScoreGlowSettings())

        let custom = PolyhaliteScoreGlowSettings(
            isEnabled: true,
            style: .sienna,
            durationSeconds: 1.18,
            glowSpread: 8.8,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PolyhaliteScoreGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PolyhaliteScoreGlowSettings(
            durationSeconds: .infinity,
            glowSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PolyhaliteScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowSpread, PolyhaliteScoreGlowSettings.minGlowSpread)
        XCTAssertEqual(extreme.glowSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, PolyhaliteScoreGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PolyhaliteScoreGlowSettings.maxAllowedComboCount)

        let nanValues = PolyhaliteScoreGlowSettings(
            durationSeconds: .nan,
            glowSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PolyhaliteScoreGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowSpread, PolyhaliteScoreGlowSettings.defaultGlowSpread)
        XCTAssertEqual(nanValues.opacity, PolyhaliteScoreGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PolyhaliteScoreGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = PolyhaliteScoreGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PolyhaliteScoreGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PolyhaliteScoreGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = PolyhaliteScoreGlowSettings(
            isEnabled: true,
            style: .sienna,
            durationSeconds: 1.2,
            glowSpread: 7.8,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowSpread, 7.8)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PolyhaliteScoreGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.54,
            glowSpread: 5.8,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowSpread, 11.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowSpread, 2.9, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowSpread, 5.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowSpread, 2.9, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PolyhaliteScoreGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PolyhaliteScoreGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PolyhaliteScoreGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, PolyhaliteScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowSpread, PolyhaliteScoreGlowSettings.minGlowSpread)
        XCTAssertEqual(loaded.opacity, PolyhaliteScoreGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PolyhaliteScoreGlowSettings.minAllowedComboCount)
    }
}
