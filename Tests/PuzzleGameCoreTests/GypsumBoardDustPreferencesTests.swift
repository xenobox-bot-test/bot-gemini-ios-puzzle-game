import XCTest
@testable import PuzzleGameCore

final class GypsumBoardDustPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GypsumBoardDustPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GypsumBoardDustPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GypsumBoardDustPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GypsumBoardDustSettings())

        let custom = GypsumBoardDustSettings(
            isEnabled: true,
            style: .drift,
            durationSeconds: 1.1,
            particleRadius: 10.5,
            opacity: 0.85,
            minClearCount: 6,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GypsumBoardDustSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GypsumBoardDustSettings(
            durationSeconds: .infinity,
            particleRadius: -0.0,
            opacity: -.infinity,
            minClearCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, GypsumBoardDustSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.particleRadius, GypsumBoardDustSettings.minParticleRadius)
        XCTAssertEqual(extreme.particleRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, GypsumBoardDustSettings.minOpacity)
        XCTAssertEqual(extreme.minClearCount, GypsumBoardDustSettings.maxAllowedClearCount)

        let nanValues = GypsumBoardDustSettings(
            durationSeconds: .nan,
            particleRadius: .nan,
            opacity: .nan,
            minClearCount: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, GypsumBoardDustSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.particleRadius, GypsumBoardDustSettings.defaultParticleRadius)
        XCTAssertEqual(nanValues.opacity, GypsumBoardDustSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minClearCount, GypsumBoardDustSettings.minAllowedClearCount)
    }

    func testResolvedDustWhenDisabledOffOrBelowThreshold() {
        let disabled = GypsumBoardDustSettings(isEnabled: false, style: .puff)
        XCTAssertFalse(disabled.resolvedDust(clearCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GypsumBoardDustSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedDust(clearCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GypsumBoardDustSettings(isEnabled: true, style: .mist, minClearCount: 6)
        let belowPlan = settings.resolvedDust(clearCount: 3, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.particleRadius.sign, .plus)
    }

    func testResolvedDustAdaptsToReduceMotion() {
        let settings = GypsumBoardDustSettings(
            isEnabled: true,
            style: .drift,
            durationSeconds: 0.9,
            particleRadius: 8.0,
            opacity: 0.78,
            minClearCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedDust(clearCount: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mist)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.particleRadius, 8.0, accuracy: 0.001)
    }

    func testResolvedDustHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GypsumBoardDustSettings(
            isEnabled: true,
            style: .puff,
            durationSeconds: 0.58,
            particleRadius: 8.0,
            opacity: 0.68,
            minClearCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedDust(clearCount: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.particleRadius, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedDust(clearCount: 4, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.particleRadius, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedDust(clearCount: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.particleRadius, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedDust(clearCount: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.particleRadius, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: GypsumBoardDustPreferences.storageKey)
        XCTAssertEqual(preferences.load(), GypsumBoardDustSettings())

        let outOfRange = #"{"isEnabled":true,"style":"puff","durationSeconds":40,"particleRadius":-5,"opacity":3,"minClearCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GypsumBoardDustPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .puff)
        XCTAssertEqual(loaded.durationSeconds, GypsumBoardDustSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.particleRadius, GypsumBoardDustSettings.minParticleRadius)
        XCTAssertEqual(loaded.opacity, GypsumBoardDustSettings.maxOpacity)
        XCTAssertEqual(loaded.minClearCount, GypsumBoardDustSettings.minAllowedClearCount)
    }
}
