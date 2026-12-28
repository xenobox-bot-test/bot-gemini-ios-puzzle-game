import XCTest
@testable import PuzzleGameCore

final class FrankliniteStreakGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: FrankliniteStreakGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "FrankliniteStreakGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = FrankliniteStreakGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), FrankliniteStreakGlowSettings())

        let custom = FrankliniteStreakGlowSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 1.4,
            glowRadius: 22.0,
            opacity: 0.9,
            minStreakCount: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), FrankliniteStreakGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = FrankliniteStreakGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minStreakCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, FrankliniteStreakGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, FrankliniteStreakGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, FrankliniteStreakGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minStreakCount, FrankliniteStreakGlowSettings.maxAllowedStreakCount)

        let nanValues = FrankliniteStreakGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minStreakCount: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, FrankliniteStreakGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, FrankliniteStreakGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, FrankliniteStreakGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minStreakCount, FrankliniteStreakGlowSettings.minAllowedStreakCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = FrankliniteStreakGlowSettings(isEnabled: false, style: .bright)
        XCTAssertFalse(disabled.resolvedGlow(streakCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = FrankliniteStreakGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(streakCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = FrankliniteStreakGlowSettings(isEnabled: true, style: .soft, minStreakCount: 5)
        let belowPlan = settings.resolvedGlow(streakCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = FrankliniteStreakGlowSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 1.5,
            glowRadius: 18.0,
            opacity: 0.85,
            minStreakCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(streakCount: 6, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 18.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = FrankliniteStreakGlowSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 0.64,
            glowRadius: 14.0,
            opacity: 0.76,
            minStreakCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(streakCount: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 28.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(streakCount: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 7.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(streakCount: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 14.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(streakCount: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 7.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: FrankliniteStreakGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), FrankliniteStreakGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bright","durationSeconds":25,"glowRadius":0.5,"opacity":4,"minStreakCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: FrankliniteStreakGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bright)
        XCTAssertEqual(loaded.durationSeconds, FrankliniteStreakGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, FrankliniteStreakGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, FrankliniteStreakGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minStreakCount, FrankliniteStreakGlowSettings.minAllowedStreakCount)
    }
}
