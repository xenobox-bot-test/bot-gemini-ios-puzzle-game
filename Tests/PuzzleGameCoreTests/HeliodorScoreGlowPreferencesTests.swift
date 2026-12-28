import XCTest
@testable import PuzzleGameCore

final class HeliodorScoreGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HeliodorScoreGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HeliodorScoreGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HeliodorScoreGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HeliodorScoreGlowSettings())

        let custom = HeliodorScoreGlowSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.9,
            radiusPoints: 36.0,
            opacity: 0.9,
            minScoreGain: 32,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HeliodorScoreGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HeliodorScoreGlowSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minScoreGain: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, HeliodorScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, HeliodorScoreGlowSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, HeliodorScoreGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreGain, HeliodorScoreGlowSettings.maxAllowedScoreGain)

        let nanValues = HeliodorScoreGlowSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minScoreGain: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, HeliodorScoreGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, HeliodorScoreGlowSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, HeliodorScoreGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreGain, HeliodorScoreGlowSettings.minAllowedScoreGain)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = HeliodorScoreGlowSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedGlow(scoreGain: 64, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HeliodorScoreGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(scoreGain: 64, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HeliodorScoreGlowSettings(isEnabled: true, style: .aura, minScoreGain: 16)
        let belowPlan = settings.resolvedGlow(scoreGain: 8, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = HeliodorScoreGlowSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.8,
            radiusPoints: 28.0,
            opacity: 0.85,
            minScoreGain: 8,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(scoreGain: 32, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .aura)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 28.0, accuracy: 0.001)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HeliodorScoreGlowSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.54,
            radiusPoints: 20.0,
            opacity: 0.8,
            minScoreGain: 8,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(scoreGain: 16, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 40.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(scoreGain: 16, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(scoreGain: 16, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: HeliodorScoreGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HeliodorScoreGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minScoreGain":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HeliodorScoreGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, HeliodorScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, HeliodorScoreGlowSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, HeliodorScoreGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreGain, HeliodorScoreGlowSettings.minAllowedScoreGain)
    }
}
