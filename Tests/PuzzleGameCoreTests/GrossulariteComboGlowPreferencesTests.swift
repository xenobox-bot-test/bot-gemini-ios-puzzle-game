import XCTest
@testable import PuzzleGameCore

final class GrossulariteComboGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GrossulariteComboGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GrossulariteComboGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GrossulariteComboGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GrossulariteComboGlowSettings())

        let custom = GrossulariteComboGlowSettings(
            isEnabled: true,
            style: .honey,
            durationSeconds: 1.16,
            glowRadius: 9.2,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GrossulariteComboGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GrossulariteComboGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, GrossulariteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, GrossulariteComboGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, GrossulariteComboGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, GrossulariteComboGlowSettings.maxAllowedComboCount)

        let nanValues = GrossulariteComboGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, GrossulariteComboGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, GrossulariteComboGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, GrossulariteComboGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, GrossulariteComboGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = GrossulariteComboGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GrossulariteComboGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GrossulariteComboGlowSettings(isEnabled: true, style: .mild, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = GrossulariteComboGlowSettings(
            isEnabled: true,
            style: .honey,
            durationSeconds: 1.2,
            glowRadius: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mild)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 8.2)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GrossulariteComboGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.56,
            glowRadius: 6.4,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 12.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 6.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 3.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: GrossulariteComboGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), GrossulariteComboGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GrossulariteComboGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, GrossulariteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, GrossulariteComboGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, GrossulariteComboGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, GrossulariteComboGlowSettings.minAllowedComboCount)
    }
}
