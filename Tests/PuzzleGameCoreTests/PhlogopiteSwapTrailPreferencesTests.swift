import XCTest
@testable import PuzzleGameCore

final class PhlogopiteSwapTrailPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PhlogopiteSwapTrailPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PhlogopiteSwapTrailPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PhlogopiteSwapTrailPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PhlogopiteSwapTrailSettings())

        let custom = PhlogopiteSwapTrailSettings(
            isEnabled: true,
            style: .comet,
            durationSeconds: 0.65,
            trailWidth: 8.5,
            opacity: 0.88,
            minSwapDistance: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PhlogopiteSwapTrailSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PhlogopiteSwapTrailSettings(
            durationSeconds: .infinity,
            trailWidth: -0.0,
            opacity: -.infinity,
            minSwapDistance: 99
        )
        XCTAssertEqual(extreme.durationSeconds, PhlogopiteSwapTrailSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.trailWidth, PhlogopiteSwapTrailSettings.minTrailWidth)
        XCTAssertEqual(extreme.trailWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, PhlogopiteSwapTrailSettings.minOpacity)
        XCTAssertEqual(extreme.minSwapDistance, PhlogopiteSwapTrailSettings.maxAllowedSwapDistance)

        let nanValues = PhlogopiteSwapTrailSettings(
            durationSeconds: .nan,
            trailWidth: .nan,
            opacity: .nan,
            minSwapDistance: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, PhlogopiteSwapTrailSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.trailWidth, PhlogopiteSwapTrailSettings.defaultTrailWidth)
        XCTAssertEqual(nanValues.opacity, PhlogopiteSwapTrailSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minSwapDistance, PhlogopiteSwapTrailSettings.minAllowedSwapDistance)
    }

    func testResolvedTrailWhenDisabledOffOrBelowThreshold() {
        let disabled = PhlogopiteSwapTrailSettings(isEnabled: false, style: .arc)
        XCTAssertFalse(disabled.resolvedTrail(swapDistance: 2, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PhlogopiteSwapTrailSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTrail(swapDistance: 2, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PhlogopiteSwapTrailSettings(isEnabled: true, style: .trace, minSwapDistance: 4)
        let belowPlan = settings.resolvedTrail(swapDistance: 2, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.trailWidth.sign, .plus)
    }

    func testResolvedTrailAdaptsToReduceMotion() {
        let settings = PhlogopiteSwapTrailSettings(
            isEnabled: true,
            style: .comet,
            durationSeconds: 0.72,
            trailWidth: 6.0,
            opacity: 0.8,
            minSwapDistance: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTrail(swapDistance: 3, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .trace)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.trailWidth, 6.0, accuracy: 0.001)
    }

    func testResolvedTrailHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PhlogopiteSwapTrailSettings(
            isEnabled: true,
            style: .arc,
            durationSeconds: 0.34,
            trailWidth: 6.0,
            opacity: 0.72,
            minSwapDistance: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTrail(swapDistance: 2, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.trailWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTrail(swapDistance: 2, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.trailWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTrail(swapDistance: 2, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.trailWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTrail(swapDistance: 2, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.trailWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PhlogopiteSwapTrailPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PhlogopiteSwapTrailSettings())

        let outOfRange = #"{"isEnabled":true,"style":"arc","durationSeconds":30,"trailWidth":-4,"opacity":3,"minSwapDistance":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PhlogopiteSwapTrailPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .arc)
        XCTAssertEqual(loaded.durationSeconds, PhlogopiteSwapTrailSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.trailWidth, PhlogopiteSwapTrailSettings.minTrailWidth)
        XCTAssertEqual(loaded.opacity, PhlogopiteSwapTrailSettings.maxOpacity)
        XCTAssertEqual(loaded.minSwapDistance, PhlogopiteSwapTrailSettings.minAllowedSwapDistance)
    }
}
