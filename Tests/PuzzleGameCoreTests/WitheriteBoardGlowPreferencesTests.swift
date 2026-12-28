import XCTest
@testable import PuzzleGameCore

final class WitheriteBoardGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: WitheriteBoardGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "WitheriteBoardGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = WitheriteBoardGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), WitheriteBoardGlowSettings())

        let custom = WitheriteBoardGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.1,
            blurRadius: 22.0,
            opacity: 0.78,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), WitheriteBoardGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = WitheriteBoardGlowSettings(
            durationSeconds: .infinity,
            blurRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, WitheriteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.blurRadius, WitheriteBoardGlowSettings.minBlurRadius)
        XCTAssertEqual(extreme.blurRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, WitheriteBoardGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, WitheriteBoardGlowSettings.maxAllowedComboCount)

        let nanValues = WitheriteBoardGlowSettings(
            durationSeconds: .nan,
            blurRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, WitheriteBoardGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.blurRadius, WitheriteBoardGlowSettings.defaultBlurRadius)
        XCTAssertEqual(nanValues.opacity, WitheriteBoardGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, WitheriteBoardGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = WitheriteBoardGlowSettings(isEnabled: false, style: .halo)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = WitheriteBoardGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = WitheriteBoardGlowSettings(isEnabled: true, style: .ambient, minComboCount: 6)
        let belowPlan = settings.resolvedGlow(comboCount: 3, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = WitheriteBoardGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.9,
            blurRadius: 18.0,
            opacity: 0.75,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ambient)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.blurRadius, 0.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = WitheriteBoardGlowSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.65,
            blurRadius: 12.0,
            opacity: 0.62,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.blurRadius, 24.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.blurRadius, 12.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.blurRadius, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.blurRadius, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: WitheriteBoardGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), WitheriteBoardGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"halo","durationSeconds":99,"blurRadius":-10,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: WitheriteBoardGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .halo)
        XCTAssertEqual(loaded.durationSeconds, WitheriteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.blurRadius, WitheriteBoardGlowSettings.minBlurRadius)
        XCTAssertEqual(loaded.opacity, WitheriteBoardGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, WitheriteBoardGlowSettings.minAllowedComboCount)
    }
}
