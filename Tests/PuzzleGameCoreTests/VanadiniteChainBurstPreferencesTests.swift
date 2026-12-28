import XCTest
@testable import PuzzleGameCore

final class VanadiniteChainBurstPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VanadiniteChainBurstPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VanadiniteChainBurstPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VanadiniteChainBurstPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VanadiniteChainBurstSettings())

        let custom = VanadiniteChainBurstSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.95,
            radiusPoints: 48.0,
            opacity: 0.9,
            minChainCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VanadiniteChainBurstSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VanadiniteChainBurstSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minChainCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, VanadiniteChainBurstSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, VanadiniteChainBurstSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, VanadiniteChainBurstSettings.minOpacity)
        XCTAssertEqual(extreme.minChainCount, VanadiniteChainBurstSettings.maxAllowedChainCount)

        let nanValues = VanadiniteChainBurstSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minChainCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, VanadiniteChainBurstSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, VanadiniteChainBurstSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, VanadiniteChainBurstSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minChainCount, VanadiniteChainBurstSettings.minAllowedChainCount)
    }

    func testResolvedBurstWhenDisabledOffOrBelowThreshold() {
        let disabled = VanadiniteChainBurstSettings(isEnabled: false, style: .fan)
        XCTAssertFalse(disabled.resolvedBurst(chainCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VanadiniteChainBurstSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBurst(chainCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VanadiniteChainBurstSettings(isEnabled: true, style: .spark, minChainCount: 4)
        let belowPlan = settings.resolvedBurst(chainCount: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedBurstAdaptsToReduceMotion() {
        let settings = VanadiniteChainBurstSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.85,
            radiusPoints: 34.0,
            opacity: 0.84,
            minChainCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBurst(chainCount: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .spark)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 34.0, accuracy: 0.001)
    }

    func testResolvedBurstHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VanadiniteChainBurstSettings(
            isEnabled: true,
            style: .fan,
            durationSeconds: 0.52,
            radiusPoints: 26.0,
            opacity: 0.8,
            minChainCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBurst(chainCount: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 52.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBurst(chainCount: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 26.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBurst(chainCount: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 13.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: VanadiniteChainBurstPreferences.storageKey)
        XCTAssertEqual(preferences.load(), VanadiniteChainBurstSettings())

        let outOfRange = #"{"isEnabled":true,"style":"fan","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minChainCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VanadiniteChainBurstPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .fan)
        XCTAssertEqual(loaded.durationSeconds, VanadiniteChainBurstSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, VanadiniteChainBurstSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, VanadiniteChainBurstSettings.maxOpacity)
        XCTAssertEqual(loaded.minChainCount, VanadiniteChainBurstSettings.minAllowedChainCount)
    }
}
