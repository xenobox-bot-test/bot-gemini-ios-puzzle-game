import XCTest
@testable import PuzzleGameCore

final class HessoniteTimerGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HessoniteTimerGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HessoniteTimerGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HessoniteTimerGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HessoniteTimerGlowSettings())

        let custom = HessoniteTimerGlowSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.1,
            intensity: 0.9,
            opacity: 0.95,
            triggerRemainingSeconds: 20,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HessoniteTimerGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HessoniteTimerGlowSettings(
            durationSeconds: .infinity,
            intensity: -0.0,
            opacity: -.infinity,
            triggerRemainingSeconds: 180
        )
        XCTAssertEqual(extreme.durationSeconds, HessoniteTimerGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.intensity, HessoniteTimerGlowSettings.minIntensity)
        XCTAssertEqual(extreme.intensity.sign, .plus)
        XCTAssertEqual(extreme.opacity, HessoniteTimerGlowSettings.minOpacity)
        XCTAssertEqual(extreme.triggerRemainingSeconds, HessoniteTimerGlowSettings.maxAllowedRemainingSeconds)

        let nanValues = HessoniteTimerGlowSettings(
            durationSeconds: .nan,
            intensity: .nan,
            opacity: .nan,
            triggerRemainingSeconds: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, HessoniteTimerGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.intensity, HessoniteTimerGlowSettings.defaultIntensity)
        XCTAssertEqual(nanValues.opacity, HessoniteTimerGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.triggerRemainingSeconds, HessoniteTimerGlowSettings.minAllowedRemainingSeconds)
    }

    func testResolvedGlowWhenDisabledOffOrOutsideWindow() {
        let disabled = HessoniteTimerGlowSettings(isEnabled: false, style: .amber)
        XCTAssertFalse(disabled.resolvedGlow(remainingSeconds: 10, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HessoniteTimerGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(remainingSeconds: 10, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HessoniteTimerGlowSettings(isEnabled: true, style: .ember, triggerRemainingSeconds: 12)
        let abovePlan = settings.resolvedGlow(remainingSeconds: 20, intensityScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(abovePlan.isVisible)
        XCTAssertEqual(abovePlan.durationSeconds.sign, .plus)

        let negativePlan = settings.resolvedGlow(remainingSeconds: -1, intensityScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(negativePlan.isVisible)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = HessoniteTimerGlowSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 0.9,
            intensity: 0.85,
            opacity: 0.9,
            triggerRemainingSeconds: 15,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(remainingSeconds: 8, intensityScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ember)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.intensity, 0.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HessoniteTimerGlowSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 0.6,
            intensity: 0.4,
            opacity: 0.8,
            triggerRemainingSeconds: 15,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(remainingSeconds: 10, intensityScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.intensity, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(remainingSeconds: 10, intensityScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.intensity, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(remainingSeconds: 10, intensityScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.intensity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(remainingSeconds: 10, intensityScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.intensity, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: HessoniteTimerGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HessoniteTimerGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"amber","durationSeconds":99,"intensity":-1,"opacity":4,"triggerRemainingSeconds":999,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HessoniteTimerGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .amber)
        XCTAssertEqual(loaded.durationSeconds, HessoniteTimerGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.intensity, HessoniteTimerGlowSettings.minIntensity)
        XCTAssertEqual(loaded.opacity, HessoniteTimerGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.triggerRemainingSeconds, HessoniteTimerGlowSettings.maxAllowedRemainingSeconds)
    }
}
