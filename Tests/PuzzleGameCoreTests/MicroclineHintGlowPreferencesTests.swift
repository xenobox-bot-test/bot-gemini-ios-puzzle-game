import XCTest
@testable import PuzzleGameCore

final class MicroclineHintGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MicroclineHintGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MicroclineHintGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MicroclineHintGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MicroclineHintGlowSettings())

        let custom = MicroclineHintGlowSettings(
            isEnabled: true,
            style: .teal,
            durationSeconds: 1.16,
            glowThickness: 9.2,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MicroclineHintGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MicroclineHintGlowSettings(
            durationSeconds: .infinity,
            glowThickness: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MicroclineHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowThickness, MicroclineHintGlowSettings.minGlowThickness)
        XCTAssertEqual(extreme.glowThickness.sign, .plus)
        XCTAssertEqual(extreme.opacity, MicroclineHintGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, MicroclineHintGlowSettings.maxAllowedComboCount)

        let nanValues = MicroclineHintGlowSettings(
            durationSeconds: .nan,
            glowThickness: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MicroclineHintGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowThickness, MicroclineHintGlowSettings.defaultGlowThickness)
        XCTAssertEqual(nanValues.opacity, MicroclineHintGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, MicroclineHintGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = MicroclineHintGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MicroclineHintGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MicroclineHintGlowSettings(isEnabled: true, style: .pale, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowThickness.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = MicroclineHintGlowSettings(
            isEnabled: true,
            style: .teal,
            durationSeconds: 1.2,
            glowThickness: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .pale)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowThickness, 8.2)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MicroclineHintGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.56,
            glowThickness: 6.2,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowThickness, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowThickness, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowThickness, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowThickness, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MicroclineHintGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MicroclineHintGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowThickness":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MicroclineHintGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, MicroclineHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowThickness, MicroclineHintGlowSettings.minGlowThickness)
        XCTAssertEqual(loaded.opacity, MicroclineHintGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, MicroclineHintGlowSettings.minAllowedComboCount)
    }
}
