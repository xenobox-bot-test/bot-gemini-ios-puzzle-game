import XCTest
@testable import PuzzleGameCore

final class IlmeniteSwapTrailPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: IlmeniteSwapTrailPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "IlmeniteSwapTrailPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = IlmeniteSwapTrailPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), IlmeniteSwapTrailSettings())

        let custom = IlmeniteSwapTrailSettings(
            isEnabled: true,
            style: .comet,
            durationSeconds: 0.55,
            lengthPoints: 36.0,
            opacity: 0.85,
            minSwapDistance: 2,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), IlmeniteSwapTrailSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = IlmeniteSwapTrailSettings(
            durationSeconds: .infinity,
            lengthPoints: -0.0,
            opacity: -.infinity,
            minSwapDistance: 42
        )
        XCTAssertEqual(extreme.durationSeconds, IlmeniteSwapTrailSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.lengthPoints, IlmeniteSwapTrailSettings.minLengthPoints)
        XCTAssertEqual(extreme.lengthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, IlmeniteSwapTrailSettings.minOpacity)
        XCTAssertEqual(extreme.minSwapDistance, IlmeniteSwapTrailSettings.maxAllowedSwapDistance)

        let nanValues = IlmeniteSwapTrailSettings(
            durationSeconds: .nan,
            lengthPoints: .nan,
            opacity: .nan,
            minSwapDistance: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, IlmeniteSwapTrailSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.lengthPoints, IlmeniteSwapTrailSettings.defaultLengthPoints)
        XCTAssertEqual(nanValues.opacity, IlmeniteSwapTrailSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minSwapDistance, IlmeniteSwapTrailSettings.minAllowedSwapDistance)
    }

    func testResolvedTrailWhenDisabledOffOrBelowThreshold() {
        let disabled = IlmeniteSwapTrailSettings(isEnabled: false, style: .ribbon)
        XCTAssertFalse(disabled.resolvedTrail(swapDistance: 3, lengthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = IlmeniteSwapTrailSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTrail(swapDistance: 3, lengthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = IlmeniteSwapTrailSettings(isEnabled: true, style: .streak, minSwapDistance: 4)
        let belowPlan = settings.resolvedTrail(swapDistance: 2, lengthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedTrailAdaptsToReduceMotion() {
        let settings = IlmeniteSwapTrailSettings(
            isEnabled: true,
            style: .comet,
            durationSeconds: 0.45,
            lengthPoints: 40.0,
            opacity: 0.8,
            minSwapDistance: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTrail(swapDistance: 2, lengthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .streak)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.lengthPoints, 0.0)
    }

    func testResolvedTrailHandlesNonFiniteAndNegativeZeroScale() {
        let settings = IlmeniteSwapTrailSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 0.28,
            lengthPoints: 20.0,
            opacity: 0.72,
            minSwapDistance: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTrail(swapDistance: 2, lengthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.lengthPoints, 40.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTrail(swapDistance: 2, lengthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.lengthPoints, 20.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTrail(swapDistance: 2, lengthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.lengthPoints, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTrail(swapDistance: 2, lengthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.lengthPoints, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: IlmeniteSwapTrailPreferences.storageKey)
        XCTAssertEqual(preferences.load(), IlmeniteSwapTrailSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ribbon","durationSeconds":99,"lengthPoints":-8,"opacity":4,"minSwapDistance":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: IlmeniteSwapTrailPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ribbon)
        XCTAssertEqual(loaded.durationSeconds, IlmeniteSwapTrailSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.lengthPoints, IlmeniteSwapTrailSettings.minLengthPoints)
        XCTAssertEqual(loaded.opacity, IlmeniteSwapTrailSettings.maxOpacity)
        XCTAssertEqual(loaded.minSwapDistance, IlmeniteSwapTrailSettings.minAllowedSwapDistance)
    }
}
