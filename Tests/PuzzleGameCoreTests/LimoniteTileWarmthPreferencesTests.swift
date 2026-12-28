import XCTest
@testable import PuzzleGameCore

final class LimoniteTileWarmthPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LimoniteTileWarmthPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LimoniteTileWarmthPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LimoniteTileWarmthPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LimoniteTileWarmthSettings())

        let custom = LimoniteTileWarmthSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.1,
            warmthIntensity: 0.78,
            opacity: 0.88,
            minStreakCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LimoniteTileWarmthSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LimoniteTileWarmthSettings(
            durationSeconds: .infinity,
            warmthIntensity: -0.0,
            opacity: -.infinity,
            minStreakCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, LimoniteTileWarmthSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.warmthIntensity, LimoniteTileWarmthSettings.minWarmthIntensity)
        XCTAssertEqual(extreme.warmthIntensity.sign, .plus)
        XCTAssertEqual(extreme.opacity, LimoniteTileWarmthSettings.minOpacity)
        XCTAssertEqual(extreme.minStreakCount, LimoniteTileWarmthSettings.maxAllowedStreakCount)

        let nanValues = LimoniteTileWarmthSettings(
            durationSeconds: .nan,
            warmthIntensity: .nan,
            opacity: .nan,
            minStreakCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, LimoniteTileWarmthSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.warmthIntensity, LimoniteTileWarmthSettings.defaultWarmthIntensity)
        XCTAssertEqual(nanValues.opacity, LimoniteTileWarmthSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minStreakCount, LimoniteTileWarmthSettings.minAllowedStreakCount)
    }

    func testResolvedWarmthWhenDisabledOffOrBelowThreshold() {
        let disabled = LimoniteTileWarmthSettings(isEnabled: false, style: .amber)
        XCTAssertFalse(disabled.resolvedWarmth(streakCount: 4, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LimoniteTileWarmthSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWarmth(streakCount: 4, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LimoniteTileWarmthSettings(isEnabled: true, style: .soft, minStreakCount: 6)
        let belowPlan = settings.resolvedWarmth(streakCount: 2, intensityScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.warmthIntensity.sign, .plus)
    }

    func testResolvedWarmthAdaptsToReduceMotion() {
        let settings = LimoniteTileWarmthSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.2,
            warmthIntensity: 0.7,
            opacity: 0.85,
            minStreakCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWarmth(streakCount: 5, intensityScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.warmthIntensity, 0.7, accuracy: 0.001)
    }

    func testResolvedWarmthHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LimoniteTileWarmthSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 0.62,
            warmthIntensity: 0.4,
            opacity: 0.74,
            minStreakCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWarmth(streakCount: 3, intensityScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.warmthIntensity, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedWarmth(streakCount: 3, intensityScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.warmthIntensity, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedWarmth(streakCount: 3, intensityScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.warmthIntensity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWarmth(streakCount: 3, intensityScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.warmthIntensity, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: LimoniteTileWarmthPreferences.storageKey)
        XCTAssertEqual(preferences.load(), LimoniteTileWarmthSettings())

        let outOfRange = #"{"isEnabled":true,"style":"amber","durationSeconds":40,"warmthIntensity":-2,"opacity":4,"minStreakCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LimoniteTileWarmthPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .amber)
        XCTAssertEqual(loaded.durationSeconds, LimoniteTileWarmthSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.warmthIntensity, LimoniteTileWarmthSettings.minWarmthIntensity)
        XCTAssertEqual(loaded.opacity, LimoniteTileWarmthSettings.maxOpacity)
        XCTAssertEqual(loaded.minStreakCount, LimoniteTileWarmthSettings.minAllowedStreakCount)
    }
}
