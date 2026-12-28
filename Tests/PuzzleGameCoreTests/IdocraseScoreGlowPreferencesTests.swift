import XCTest
@testable import PuzzleGameCore

final class IdocraseScoreGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: IdocraseScoreGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "IdocraseScoreGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = IdocraseScoreGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), IdocraseScoreGlowSettings())

        let custom = IdocraseScoreGlowSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 0.96,
            glowRadius: 28.0,
            opacity: 0.9,
            minScoreDelta: 100,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), IdocraseScoreGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = IdocraseScoreGlowSettings(
            durationSeconds: .infinity,
            glowRadius: -0.0,
            opacity: -.infinity,
            minScoreDelta: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, IdocraseScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowRadius, IdocraseScoreGlowSettings.minGlowRadius)
        XCTAssertEqual(extreme.glowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, IdocraseScoreGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, IdocraseScoreGlowSettings.maxAllowedScoreDelta)

        let nanValues = IdocraseScoreGlowSettings(
            durationSeconds: .nan,
            glowRadius: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, IdocraseScoreGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowRadius, IdocraseScoreGlowSettings.defaultGlowRadius)
        XCTAssertEqual(nanValues.opacity, IdocraseScoreGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, IdocraseScoreGlowSettings.minAllowedScoreDelta)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = IdocraseScoreGlowSettings(isEnabled: false, style: .halo)
        XCTAssertFalse(disabled.resolvedGlow(scoreDelta: 100, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = IdocraseScoreGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(scoreDelta: 100, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = IdocraseScoreGlowSettings(isEnabled: true, style: .soft, minScoreDelta: 120)
        let belowPlan = settings.resolvedGlow(scoreDelta: 40, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = IdocraseScoreGlowSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 0.72,
            glowRadius: 20.0,
            opacity: 0.85,
            minScoreDelta: 50,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(scoreDelta: 100, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowRadius, 0.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = IdocraseScoreGlowSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.54,
            glowRadius: 16.0,
            opacity: 0.78,
            minScoreDelta: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(scoreDelta: 100, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowRadius, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(scoreDelta: 100, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowRadius, 16.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(scoreDelta: 100, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowRadius, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(scoreDelta: 100, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowRadius, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: IdocraseScoreGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), IdocraseScoreGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"halo","durationSeconds":99,"glowRadius":-10,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: IdocraseScoreGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .halo)
        XCTAssertEqual(loaded.durationSeconds, IdocraseScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowRadius, IdocraseScoreGlowSettings.minGlowRadius)
        XCTAssertEqual(loaded.opacity, IdocraseScoreGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, IdocraseScoreGlowSettings.minAllowedScoreDelta)
    }
}
