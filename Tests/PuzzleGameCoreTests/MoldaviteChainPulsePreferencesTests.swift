import XCTest
@testable import PuzzleGameCore

final class MoldaviteChainPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MoldaviteChainPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MoldaviteChainPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MoldaviteChainPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MoldaviteChainPulseSettings())

        let custom = MoldaviteChainPulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.0,
            radiusPoints: 44.0,
            opacity: 0.88,
            minChainLength: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MoldaviteChainPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MoldaviteChainPulseSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minChainLength: 99
        )
        XCTAssertEqual(extreme.durationSeconds, MoldaviteChainPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, MoldaviteChainPulseSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, MoldaviteChainPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minChainLength, MoldaviteChainPulseSettings.maxAllowedChainLength)

        let nanValues = MoldaviteChainPulseSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minChainLength: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MoldaviteChainPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, MoldaviteChainPulseSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, MoldaviteChainPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minChainLength, MoldaviteChainPulseSettings.minAllowedChainLength)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = MoldaviteChainPulseSettings(isEnabled: false, style: .sweep)
        XCTAssertFalse(disabled.resolvedPulse(chainLength: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MoldaviteChainPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(chainLength: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MoldaviteChainPulseSettings(isEnabled: true, style: .ring, minChainLength: 4)
        let belowPlan = settings.resolvedPulse(chainLength: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = MoldaviteChainPulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 0.9,
            radiusPoints: 32.0,
            opacity: 0.8,
            minChainLength: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(chainLength: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ring)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 32.0, accuracy: 0.001)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MoldaviteChainPulseSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 0.6,
            radiusPoints: 24.0,
            opacity: 0.76,
            minChainLength: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(chainLength: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(chainLength: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(chainLength: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: MoldaviteChainPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), MoldaviteChainPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sweep","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minChainLength":-2,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MoldaviteChainPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sweep)
        XCTAssertEqual(loaded.durationSeconds, MoldaviteChainPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, MoldaviteChainPulseSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, MoldaviteChainPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minChainLength, MoldaviteChainPulseSettings.minAllowedChainLength)
    }
}
