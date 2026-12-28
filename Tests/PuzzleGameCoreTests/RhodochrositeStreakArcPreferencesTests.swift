import XCTest
@testable import PuzzleGameCore

final class RhodochrositeStreakArcPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: RhodochrositeStreakArcPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "RhodochrositeStreakArcPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = RhodochrositeStreakArcPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), RhodochrositeStreakArcSettings())

        let custom = RhodochrositeStreakArcSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 1.4,
            arcHeight: 30.0,
            opacity: 0.92,
            minStreakCount: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), RhodochrositeStreakArcSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = RhodochrositeStreakArcSettings(
            durationSeconds: .infinity,
            arcHeight: -0.0,
            opacity: -.infinity,
            minStreakCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, RhodochrositeStreakArcSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.arcHeight, RhodochrositeStreakArcSettings.minArcHeight)
        XCTAssertEqual(extreme.arcHeight.sign, .plus)
        XCTAssertEqual(extreme.opacity, RhodochrositeStreakArcSettings.minOpacity)
        XCTAssertEqual(extreme.minStreakCount, RhodochrositeStreakArcSettings.maxAllowedStreakCount)

        let nanValues = RhodochrositeStreakArcSettings(
            durationSeconds: .nan,
            arcHeight: .nan,
            opacity: .nan,
            minStreakCount: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, RhodochrositeStreakArcSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.arcHeight, RhodochrositeStreakArcSettings.defaultArcHeight)
        XCTAssertEqual(nanValues.opacity, RhodochrositeStreakArcSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minStreakCount, RhodochrositeStreakArcSettings.minAllowedStreakCount)
    }

    func testResolvedArcWhenDisabledOffOrBelowThreshold() {
        let disabled = RhodochrositeStreakArcSettings(isEnabled: false, style: .curve)
        XCTAssertFalse(disabled.resolvedArc(streakCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = RhodochrositeStreakArcSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedArc(streakCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = RhodochrositeStreakArcSettings(isEnabled: true, style: .thin, minStreakCount: 5)
        let belowPlan = settings.resolvedArc(streakCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.arcHeight.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedArcAdaptsToReduceMotion() {
        let settings = RhodochrositeStreakArcSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 1.5,
            arcHeight: 24.0,
            opacity: 0.85,
            minStreakCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedArc(streakCount: 6, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.arcHeight, 24.0)
    }

    func testResolvedArcHandlesNonFiniteAndNegativeZeroScale() {
        let settings = RhodochrositeStreakArcSettings(
            isEnabled: true,
            style: .curve,
            durationSeconds: 0.66,
            arcHeight: 20.0,
            opacity: 0.78,
            minStreakCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedArc(streakCount: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.arcHeight, 40.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedArc(streakCount: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.arcHeight, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedArc(streakCount: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.arcHeight, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedArc(streakCount: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.arcHeight, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: RhodochrositeStreakArcPreferences.storageKey)
        XCTAssertEqual(preferences.load(), RhodochrositeStreakArcSettings())

        let outOfRange = #"{"isEnabled":true,"style":"curve","durationSeconds":25,"arcHeight":0.5,"opacity":4,"minStreakCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: RhodochrositeStreakArcPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .curve)
        XCTAssertEqual(loaded.durationSeconds, RhodochrositeStreakArcSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.arcHeight, RhodochrositeStreakArcSettings.minArcHeight)
        XCTAssertEqual(loaded.opacity, RhodochrositeStreakArcSettings.maxOpacity)
        XCTAssertEqual(loaded.minStreakCount, RhodochrositeStreakArcSettings.minAllowedStreakCount)
    }
}
