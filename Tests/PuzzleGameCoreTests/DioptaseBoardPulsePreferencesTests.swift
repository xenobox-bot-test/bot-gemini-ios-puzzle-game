import XCTest
@testable import PuzzleGameCore

final class DioptaseBoardPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: DioptaseBoardPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "DioptaseBoardPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = DioptaseBoardPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), DioptaseBoardPulseSettings())

        let custom = DioptaseBoardPulseSettings(
            isEnabled: true,
            style: .bloom,
            cycleSeconds: 2.4,
            scaleDelta: 0.06,
            opacity: 0.8,
            minStreakLevel: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), DioptaseBoardPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = DioptaseBoardPulseSettings(
            cycleSeconds: .infinity,
            scaleDelta: -0.0,
            opacity: -.infinity,
            minStreakLevel: 99
        )
        XCTAssertEqual(extreme.cycleSeconds, DioptaseBoardPulseSettings.maxCycleSeconds)
        XCTAssertEqual(extreme.scaleDelta, 0.0)
        XCTAssertEqual(extreme.scaleDelta.sign, .plus)
        XCTAssertEqual(extreme.opacity, DioptaseBoardPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minStreakLevel, DioptaseBoardPulseSettings.maxAllowedStreakLevel)

        let nanValues = DioptaseBoardPulseSettings(
            cycleSeconds: .nan,
            scaleDelta: .nan,
            opacity: .nan,
            minStreakLevel: -3
        )
        XCTAssertEqual(nanValues.cycleSeconds, DioptaseBoardPulseSettings.defaultCycleSeconds)
        XCTAssertEqual(nanValues.scaleDelta, DioptaseBoardPulseSettings.defaultScaleDelta)
        XCTAssertEqual(nanValues.opacity, DioptaseBoardPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minStreakLevel, DioptaseBoardPulseSettings.minAllowedStreakLevel)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = DioptaseBoardPulseSettings(isEnabled: false, style: .ripple)
        XCTAssertFalse(disabled.resolvedPulse(streakLevel: 5, speedScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = DioptaseBoardPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(streakLevel: 5, speedScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = DioptaseBoardPulseSettings(isEnabled: true, style: .breath, minStreakLevel: 4)
        let belowPlan = settings.resolvedPulse(streakLevel: 2, speedScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.cycleSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = DioptaseBoardPulseSettings(
            isEnabled: true,
            style: .bloom,
            cycleSeconds: 2.0,
            scaleDelta: 0.05,
            opacity: 0.75,
            minStreakLevel: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(streakLevel: 4, speedScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .breath)
        XCTAssertEqual(plan.cycleSeconds, 0.0)
        XCTAssertEqual(plan.scaleDelta, 0.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = DioptaseBoardPulseSettings(
            isEnabled: true,
            style: .ripple,
            cycleSeconds: 1.6,
            scaleDelta: 0.04,
            opacity: 0.65,
            minStreakLevel: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(streakLevel: 4, speedScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.cycleSeconds, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(streakLevel: 4, speedScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.cycleSeconds, 1.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(streakLevel: 4, speedScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.cycleSeconds, 0.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: DioptaseBoardPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), DioptaseBoardPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ripple","cycleSeconds":99,"scaleDelta":-5,"opacity":4,"minStreakLevel":-2,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: DioptaseBoardPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ripple)
        XCTAssertEqual(loaded.cycleSeconds, DioptaseBoardPulseSettings.maxCycleSeconds)
        XCTAssertEqual(loaded.scaleDelta, DioptaseBoardPulseSettings.minScaleDelta)
        XCTAssertEqual(loaded.opacity, DioptaseBoardPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minStreakLevel, DioptaseBoardPulseSettings.minAllowedStreakLevel)
    }
}
