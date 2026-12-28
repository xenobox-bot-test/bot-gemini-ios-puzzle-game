import XCTest
@testable import PuzzleGameCore

final class HarmotomeTileSlidePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HarmotomeTileSlidePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HarmotomeTileSlidePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HarmotomeTileSlidePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HarmotomeTileSlideSettings())

        let custom = HarmotomeTileSlideSettings(
            isEnabled: true,
            style: .silk,
            durationSeconds: 0.4,
            overshootPoints: 8.0,
            opacity: 0.96,
            minDistanceCells: 2,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HarmotomeTileSlideSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HarmotomeTileSlideSettings(
            durationSeconds: .infinity,
            overshootPoints: -0.0,
            opacity: -.infinity,
            minDistanceCells: 99
        )
        XCTAssertEqual(extreme.durationSeconds, HarmotomeTileSlideSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.overshootPoints, HarmotomeTileSlideSettings.minOvershootPoints)
        XCTAssertEqual(extreme.overshootPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, HarmotomeTileSlideSettings.minOpacity)
        XCTAssertEqual(extreme.minDistanceCells, HarmotomeTileSlideSettings.maxAllowedDistanceCells)

        let nanValues = HarmotomeTileSlideSettings(
            durationSeconds: .nan,
            overshootPoints: .nan,
            opacity: .nan,
            minDistanceCells: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, HarmotomeTileSlideSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.overshootPoints, HarmotomeTileSlideSettings.defaultOvershootPoints)
        XCTAssertEqual(nanValues.opacity, HarmotomeTileSlideSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minDistanceCells, HarmotomeTileSlideSettings.minAllowedDistanceCells)
    }

    func testResolvedSlideWhenDisabledOffOrBelowThreshold() {
        let disabled = HarmotomeTileSlideSettings(isEnabled: false, style: .silk)
        XCTAssertFalse(disabled.resolvedSlide(distanceCells: 3, overshootScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HarmotomeTileSlideSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSlide(distanceCells: 3, overshootScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HarmotomeTileSlideSettings(isEnabled: true, style: .glide, minDistanceCells: 4)
        let belowPlan = settings.resolvedSlide(distanceCells: 2, overshootScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSlideAdaptsToReduceMotion() {
        let settings = HarmotomeTileSlideSettings(
            isEnabled: true,
            style: .silk,
            durationSeconds: 0.36,
            overshootPoints: 6.0,
            opacity: 0.9,
            minDistanceCells: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSlide(distanceCells: 3, overshootScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .snap)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.overshootPoints, 0.0)
    }

    func testResolvedSlideHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HarmotomeTileSlideSettings(
            isEnabled: true,
            style: .glide,
            durationSeconds: 0.24,
            overshootPoints: 6.0,
            opacity: 0.92,
            minDistanceCells: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSlide(distanceCells: 3, overshootScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.overshootPoints, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSlide(distanceCells: 3, overshootScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.overshootPoints, 6.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSlide(distanceCells: 3, overshootScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.overshootPoints, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSlide(distanceCells: 3, overshootScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.overshootPoints, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: HarmotomeTileSlidePreferences.storageKey)
        XCTAssertEqual(preferences.load(), HarmotomeTileSlideSettings())

        let outOfRange = #"{"isEnabled":true,"style":"silk","durationSeconds":99,"overshootPoints":-10,"opacity":4,"minDistanceCells":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HarmotomeTileSlidePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .silk)
        XCTAssertEqual(loaded.durationSeconds, HarmotomeTileSlideSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.overshootPoints, HarmotomeTileSlideSettings.minOvershootPoints)
        XCTAssertEqual(loaded.opacity, HarmotomeTileSlideSettings.maxOpacity)
        XCTAssertEqual(loaded.minDistanceCells, HarmotomeTileSlideSettings.minAllowedDistanceCells)
    }
}
