import XCTest
@testable import PuzzleGameCore

final class PyrolusiteMatchGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PyrolusiteMatchGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PyrolusiteMatchGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PyrolusiteMatchGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PyrolusiteMatchGlowSettings())

        let custom = PyrolusiteMatchGlowSettings(
            isEnabled: true,
            style: .charcoal,
            durationSeconds: 1.08,
            glowWidth: 8.6,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PyrolusiteMatchGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PyrolusiteMatchGlowSettings(
            durationSeconds: .infinity,
            glowWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PyrolusiteMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowWidth, PyrolusiteMatchGlowSettings.minGlowWidth)
        XCTAssertEqual(extreme.glowWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, PyrolusiteMatchGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PyrolusiteMatchGlowSettings.maxAllowedComboCount)

        let nanValues = PyrolusiteMatchGlowSettings(
            durationSeconds: .nan,
            glowWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PyrolusiteMatchGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowWidth, PyrolusiteMatchGlowSettings.defaultGlowWidth)
        XCTAssertEqual(nanValues.opacity, PyrolusiteMatchGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PyrolusiteMatchGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = PyrolusiteMatchGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PyrolusiteMatchGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PyrolusiteMatchGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = PyrolusiteMatchGlowSettings(
            isEnabled: true,
            style: .charcoal,
            durationSeconds: 1.12,
            glowWidth: 7.4,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowWidth, 7.4)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PyrolusiteMatchGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.52,
            glowWidth: 5.6,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowWidth, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowWidth, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowWidth, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowWidth, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PyrolusiteMatchGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PyrolusiteMatchGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PyrolusiteMatchGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, PyrolusiteMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowWidth, PyrolusiteMatchGlowSettings.minGlowWidth)
        XCTAssertEqual(loaded.opacity, PyrolusiteMatchGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PyrolusiteMatchGlowSettings.minAllowedComboCount)
    }
}
