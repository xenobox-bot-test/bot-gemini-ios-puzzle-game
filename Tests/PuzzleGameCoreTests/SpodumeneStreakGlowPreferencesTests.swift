import XCTest
@testable import PuzzleGameCore

final class SpodumeneStreakGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SpodumeneStreakGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SpodumeneStreakGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SpodumeneStreakGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SpodumeneStreakGlowSettings())

        let custom = SpodumeneStreakGlowSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.2,
            blurPoints: 22.0,
            intensity: 0.85,
            minStreakLength: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SpodumeneStreakGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SpodumeneStreakGlowSettings(
            durationSeconds: .infinity,
            blurPoints: -0.0,
            intensity: -.infinity,
            minStreakLength: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SpodumeneStreakGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.blurPoints, SpodumeneStreakGlowSettings.minBlurPoints)
        XCTAssertEqual(extreme.blurPoints.sign, .plus)
        XCTAssertEqual(extreme.intensity, SpodumeneStreakGlowSettings.minIntensity)
        XCTAssertEqual(extreme.minStreakLength, SpodumeneStreakGlowSettings.maxAllowedStreakLength)

        let nanValues = SpodumeneStreakGlowSettings(
            durationSeconds: .nan,
            blurPoints: .nan,
            intensity: .nan,
            minStreakLength: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SpodumeneStreakGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.blurPoints, SpodumeneStreakGlowSettings.defaultBlurPoints)
        XCTAssertEqual(nanValues.intensity, SpodumeneStreakGlowSettings.defaultIntensity)
        XCTAssertEqual(nanValues.minStreakLength, SpodumeneStreakGlowSettings.minAllowedStreakLength)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = SpodumeneStreakGlowSettings(isEnabled: false, style: .aura)
        XCTAssertFalse(disabled.resolvedGlow(streakLength: 10, boostScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SpodumeneStreakGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(streakLength: 10, boostScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SpodumeneStreakGlowSettings(isEnabled: true, style: .rim, minStreakLength: 4)
        let belowPlan = settings.resolvedGlow(streakLength: 2, boostScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = SpodumeneStreakGlowSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.0,
            blurPoints: 16.0,
            intensity: 0.7,
            minStreakLength: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(streakLength: 5, boostScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .rim)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.blurPoints, 16.0, accuracy: 0.001)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SpodumeneStreakGlowSettings(
            isEnabled: true,
            style: .aura,
            durationSeconds: 0.8,
            blurPoints: 12.0,
            intensity: 0.6,
            minStreakLength: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(streakLength: 4, boostScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.blurPoints, 24.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(streakLength: 4, boostScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.blurPoints, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(streakLength: 4, boostScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.blurPoints, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: SpodumeneStreakGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SpodumeneStreakGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"aura","durationSeconds":99,"blurPoints":-5,"intensity":4,"minStreakLength":-8,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SpodumeneStreakGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .aura)
        XCTAssertEqual(loaded.durationSeconds, SpodumeneStreakGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.blurPoints, SpodumeneStreakGlowSettings.minBlurPoints)
        XCTAssertEqual(loaded.intensity, SpodumeneStreakGlowSettings.maxIntensity)
        XCTAssertEqual(loaded.minStreakLength, SpodumeneStreakGlowSettings.minAllowedStreakLength)
    }
}
