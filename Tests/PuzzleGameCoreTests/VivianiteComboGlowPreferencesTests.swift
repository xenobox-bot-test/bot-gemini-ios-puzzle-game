import XCTest
@testable import PuzzleGameCore

final class VivianiteComboGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VivianiteComboGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VivianiteComboGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VivianiteComboGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VivianiteComboGlowSettings())

        let custom = VivianiteComboGlowSettings(
            isEnabled: true,
            style: .indigo,
            durationSeconds: 1.22,
            glowRadius: 9.0,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VivianiteComboGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VivianiteComboGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, VivianiteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, VivianiteComboGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, VivianiteComboGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, VivianiteComboGlowSettings.maxAllowedComboCount)

        let nanValues = VivianiteComboGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, VivianiteComboGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, VivianiteComboGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, VivianiteComboGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, VivianiteComboGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = VivianiteComboGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VivianiteComboGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VivianiteComboGlowSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = VivianiteComboGlowSettings(
            isEnabled: true,
            style: .indigo,
            durationSeconds: 1.28,
            glowRadius: 8.6,
            opacity: 0.92,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 8.6)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VivianiteComboGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.56,
            glowRadius: 6.2,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: VivianiteComboGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), VivianiteComboGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VivianiteComboGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, VivianiteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, VivianiteComboGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, VivianiteComboGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, VivianiteComboGlowSettings.minAllowedComboCount)
    }
}
