import XCTest
@testable import PuzzleGameCore

final class SkutteruditeBoardGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SkutteruditeBoardGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SkutteruditeBoardGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SkutteruditeBoardGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SkutteruditeBoardGlowSettings())

        let custom = SkutteruditeBoardGlowSettings(
            isEnabled: true,
            style: .aurora,
            durationSeconds: 1.4,
            glowRadius: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SkutteruditeBoardGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SkutteruditeBoardGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SkutteruditeBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, SkutteruditeBoardGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, SkutteruditeBoardGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SkutteruditeBoardGlowSettings.maxAllowedComboCount)

        let nanValues = SkutteruditeBoardGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SkutteruditeBoardGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, SkutteruditeBoardGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, SkutteruditeBoardGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SkutteruditeBoardGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = SkutteruditeBoardGlowSettings(isEnabled: false, style: .radiant)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SkutteruditeBoardGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SkutteruditeBoardGlowSettings(isEnabled: true, style: .faint, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = SkutteruditeBoardGlowSettings(
            isEnabled: true,
            style: .aurora,
            durationSeconds: 1.2,
            glowRadius: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .faint)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 4.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SkutteruditeBoardGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.68,
            glowRadius: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SkutteruditeBoardGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SkutteruditeBoardGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"radiant","durationSeconds":25,"glowRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SkutteruditeBoardGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .radiant)
        XCTAssertEqual(loaded.durationSeconds, SkutteruditeBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, SkutteruditeBoardGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, SkutteruditeBoardGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SkutteruditeBoardGlowSettings.minAllowedComboCount)
    }
}
