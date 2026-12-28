import XCTest
@testable import PuzzleGameCore

final class AnhydriteStreakGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AnhydriteStreakGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AnhydriteStreakGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AnhydriteStreakGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AnhydriteStreakGlowSettings())

        let custom = AnhydriteStreakGlowSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.2,
            glowWidth: 9.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AnhydriteStreakGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AnhydriteStreakGlowSettings(
            durationSeconds: .infinity,
            glowWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AnhydriteStreakGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowWidth, AnhydriteStreakGlowSettings.minGlowWidth)
        XCTAssertEqual(extreme.glowWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, AnhydriteStreakGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AnhydriteStreakGlowSettings.maxAllowedComboCount)

        let nanValues = AnhydriteStreakGlowSettings(
            durationSeconds: .nan,
            glowWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AnhydriteStreakGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowWidth, AnhydriteStreakGlowSettings.defaultGlowWidth)
        XCTAssertEqual(nanValues.opacity, AnhydriteStreakGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AnhydriteStreakGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = AnhydriteStreakGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AnhydriteStreakGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AnhydriteStreakGlowSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = AnhydriteStreakGlowSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.25,
            glowWidth: 8.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowWidth, 8.5)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AnhydriteStreakGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.62,
            glowWidth: 8.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowWidth, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowWidth, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowWidth, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowWidth, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AnhydriteStreakGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AnhydriteStreakGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AnhydriteStreakGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, AnhydriteStreakGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowWidth, AnhydriteStreakGlowSettings.minGlowWidth)
        XCTAssertEqual(loaded.opacity, AnhydriteStreakGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AnhydriteStreakGlowSettings.minAllowedComboCount)
    }
}
