import XCTest
@testable import PuzzleGameCore

final class MiargyriteBoardGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MiargyriteBoardGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MiargyriteBoardGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MiargyriteBoardGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MiargyriteBoardGlowSettings())

        let custom = MiargyriteBoardGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.4,
            glowRadius: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MiargyriteBoardGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MiargyriteBoardGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MiargyriteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, MiargyriteBoardGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, MiargyriteBoardGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, MiargyriteBoardGlowSettings.maxAllowedComboCount)

        let nanValues = MiargyriteBoardGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MiargyriteBoardGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, MiargyriteBoardGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, MiargyriteBoardGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, MiargyriteBoardGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = MiargyriteBoardGlowSettings(isEnabled: false, style: .warm)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MiargyriteBoardGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MiargyriteBoardGlowSettings(isEnabled: true, style: .faint, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = MiargyriteBoardGlowSettings(
            isEnabled: true,
            style: .radiant,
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
        let settings = MiargyriteBoardGlowSettings(
            isEnabled: true,
            style: .warm,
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
        defaults.set(Data("corrupt".utf8), forKey: MiargyriteBoardGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MiargyriteBoardGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"warm","durationSeconds":25,"glowRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MiargyriteBoardGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .warm)
        XCTAssertEqual(loaded.durationSeconds, MiargyriteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, MiargyriteBoardGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, MiargyriteBoardGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, MiargyriteBoardGlowSettings.minAllowedComboCount)
    }
}
