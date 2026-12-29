import XCTest
@testable import PuzzleGameCore

final class CryoliteMatchGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CryoliteMatchGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CryoliteMatchGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CryoliteMatchGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CryoliteMatchGlowSettings())

        let custom = CryoliteMatchGlowSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.2,
            glowRadius: 9.0,
            opacity: 0.94,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CryoliteMatchGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CryoliteMatchGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CryoliteMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, CryoliteMatchGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, CryoliteMatchGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CryoliteMatchGlowSettings.maxAllowedComboCount)

        let nanValues = CryoliteMatchGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CryoliteMatchGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, CryoliteMatchGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, CryoliteMatchGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CryoliteMatchGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = CryoliteMatchGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CryoliteMatchGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CryoliteMatchGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = CryoliteMatchGlowSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.25,
            glowRadius: 8.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 8.4)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CryoliteMatchGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.55,
            glowRadius: 6.0,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CryoliteMatchGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CryoliteMatchGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CryoliteMatchGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, CryoliteMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, CryoliteMatchGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, CryoliteMatchGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CryoliteMatchGlowSettings.minAllowedComboCount)
    }
}
