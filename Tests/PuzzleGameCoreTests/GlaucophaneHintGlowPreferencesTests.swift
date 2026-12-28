import XCTest
@testable import PuzzleGameCore

final class GlaucophaneHintGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GlaucophaneHintGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GlaucophaneHintGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GlaucophaneHintGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GlaucophaneHintGlowSettings())

        let custom = GlaucophaneHintGlowSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.5,
            glowRadius: 22.0,
            opacity: 0.9,
            minIdleSeconds: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GlaucophaneHintGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GlaucophaneHintGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, GlaucophaneHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, GlaucophaneHintGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, GlaucophaneHintGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, GlaucophaneHintGlowSettings.maxAllowedIdleSeconds)

        let nanValues = GlaucophaneHintGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minIdleSeconds: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, GlaucophaneHintGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, GlaucophaneHintGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, GlaucophaneHintGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, GlaucophaneHintGlowSettings.minAllowedIdleSeconds)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = GlaucophaneHintGlowSettings(isEnabled: false, style: .aura)
        XCTAssertFalse(disabled.resolvedGlow(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GlaucophaneHintGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GlaucophaneHintGlowSettings(isEnabled: true, style: .soft, minIdleSeconds: 9)
        let belowPlan = settings.resolvedGlow(idleSeconds: 3, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = GlaucophaneHintGlowSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.6,
            glowRadius: 20.0,
            opacity: 0.85,
            minIdleSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(idleSeconds: 8, scaleMultiplier: 1.8, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 20.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GlaucophaneHintGlowSettings(
            isEnabled: true,
            style: .aura,
            durationSeconds: 0.82,
            glowRadius: 16.0,
            opacity: 0.74,
            minIdleSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(idleSeconds: 6, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(idleSeconds: 6, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(idleSeconds: 6, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(idleSeconds: 6, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: GlaucophaneHintGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), GlaucophaneHintGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"aura","durationSeconds":40,"glowRadius":0.5,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GlaucophaneHintGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .aura)
        XCTAssertEqual(loaded.durationSeconds, GlaucophaneHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, GlaucophaneHintGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, GlaucophaneHintGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, GlaucophaneHintGlowSettings.minAllowedIdleSeconds)
    }
}
