import XCTest
@testable import PuzzleGameCore

final class WeisbachiteBoardGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: WeisbachiteBoardGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "WeisbachiteBoardGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = WeisbachiteBoardGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), WeisbachiteBoardGlowSettings())

        let custom = WeisbachiteBoardGlowSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.15,
            glowRadius: 10.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), WeisbachiteBoardGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = WeisbachiteBoardGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, WeisbachiteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, WeisbachiteBoardGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, WeisbachiteBoardGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, WeisbachiteBoardGlowSettings.maxAllowedComboCount)

        let nanValues = WeisbachiteBoardGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, WeisbachiteBoardGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, WeisbachiteBoardGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, WeisbachiteBoardGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, WeisbachiteBoardGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = WeisbachiteBoardGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = WeisbachiteBoardGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = WeisbachiteBoardGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = WeisbachiteBoardGlowSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.2,
            glowRadius: 9.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 9.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = WeisbachiteBoardGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.6,
            glowRadius: 8.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: WeisbachiteBoardGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), WeisbachiteBoardGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: WeisbachiteBoardGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, WeisbachiteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, WeisbachiteBoardGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, WeisbachiteBoardGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, WeisbachiteBoardGlowSettings.minAllowedComboCount)
    }
}
