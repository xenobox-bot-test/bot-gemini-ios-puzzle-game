import XCTest
@testable import PuzzleGameCore

final class BrazilianiteBoardGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BrazilianiteBoardGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BrazilianiteBoardGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BrazilianiteBoardGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BrazilianiteBoardGlowSettings())

        let custom = BrazilianiteBoardGlowSettings(
            isEnabled: true,
            style: .chartreuse,
            durationSeconds: 1.45,
            glowRadius: 10.4,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BrazilianiteBoardGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BrazilianiteBoardGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BrazilianiteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, BrazilianiteBoardGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, BrazilianiteBoardGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BrazilianiteBoardGlowSettings.maxAllowedComboCount)

        let nanValues = BrazilianiteBoardGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BrazilianiteBoardGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, BrazilianiteBoardGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, BrazilianiteBoardGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BrazilianiteBoardGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = BrazilianiteBoardGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BrazilianiteBoardGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BrazilianiteBoardGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = BrazilianiteBoardGlowSettings(
            isEnabled: true,
            style: .chartreuse,
            durationSeconds: 1.5,
            glowRadius: 9.8,
            opacity: 0.92,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 9.8)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BrazilianiteBoardGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.62,
            glowRadius: 7.4,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 14.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 3.7, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 7.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 3.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BrazilianiteBoardGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BrazilianiteBoardGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BrazilianiteBoardGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, BrazilianiteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, BrazilianiteBoardGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, BrazilianiteBoardGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BrazilianiteBoardGlowSettings.minAllowedComboCount)
    }
}
