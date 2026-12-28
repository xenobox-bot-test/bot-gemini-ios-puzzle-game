import XCTest
@testable import PuzzleGameCore

final class CovelliteHintGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CovelliteHintGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CovelliteHintGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CovelliteHintGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CovelliteHintGlowSettings())

        let custom = CovelliteHintGlowSettings(
            isEnabled: true,
            style: .cobalt,
            durationSeconds: 1.12,
            glowSpread: 8.8,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CovelliteHintGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CovelliteHintGlowSettings(
            durationSeconds: .infinity,
            glowSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CovelliteHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowSpread, CovelliteHintGlowSettings.minGlowSpread)
        XCTAssertEqual(extreme.glowSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, CovelliteHintGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CovelliteHintGlowSettings.maxAllowedComboCount)

        let nanValues = CovelliteHintGlowSettings(
            durationSeconds: .nan,
            glowSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CovelliteHintGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowSpread, CovelliteHintGlowSettings.defaultGlowSpread)
        XCTAssertEqual(nanValues.opacity, CovelliteHintGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CovelliteHintGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = CovelliteHintGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CovelliteHintGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CovelliteHintGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = CovelliteHintGlowSettings(
            isEnabled: true,
            style: .cobalt,
            durationSeconds: 1.16,
            glowSpread: 7.8,
            opacity: 0.88,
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
        let settings = CovelliteHintGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.52,
            glowSpread: 6.2,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowSpread, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowSpread, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowSpread, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowSpread, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CovelliteHintGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CovelliteHintGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CovelliteHintGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, CovelliteHintGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowSpread, CovelliteHintGlowSettings.minGlowSpread)
        XCTAssertEqual(loaded.opacity, CovelliteHintGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CovelliteHintGlowSettings.minAllowedComboCount)
    }
}
