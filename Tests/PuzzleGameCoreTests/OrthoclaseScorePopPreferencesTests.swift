import XCTest
@testable import PuzzleGameCore

final class OrthoclaseScorePopPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: OrthoclaseScorePopPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "OrthoclaseScorePopPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = OrthoclaseScorePopPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), OrthoclaseScorePopSettings())

        let custom = OrthoclaseScorePopSettings(
            isEnabled: true,
            style: .bounce,
            durationSeconds: 0.68,
            popScale: 1.45,
            opacity: 0.95,
            minScoreDelta: 120,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), OrthoclaseScorePopSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = OrthoclaseScorePopSettings(
            durationSeconds: .infinity,
            popScale: -0.0,
            opacity: -.infinity,
            minScoreDelta: 50000
        )
        XCTAssertEqual(extreme.durationSeconds, OrthoclaseScorePopSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.popScale, OrthoclaseScorePopSettings.minPopScale)
        XCTAssertEqual(extreme.popScale.sign, .plus)
        XCTAssertEqual(extreme.opacity, OrthoclaseScorePopSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, OrthoclaseScorePopSettings.maxAllowedScoreDelta)

        let nanValues = OrthoclaseScorePopSettings(
            durationSeconds: .nan,
            popScale: .nan,
            opacity: .nan,
            minScoreDelta: -10
        )
        XCTAssertEqual(nanValues.durationSeconds, OrthoclaseScorePopSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.popScale, OrthoclaseScorePopSettings.defaultPopScale)
        XCTAssertEqual(nanValues.opacity, OrthoclaseScorePopSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, OrthoclaseScorePopSettings.minAllowedScoreDelta)
    }

    func testResolvedPopWhenDisabledOffOrBelowThreshold() {
        let disabled = OrthoclaseScorePopSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedPop(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = OrthoclaseScorePopSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPop(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = OrthoclaseScorePopSettings(isEnabled: true, style: .gentle, minScoreDelta: 300)
        let belowPlan = settings.resolvedPop(scoreDelta: 100, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPopAdaptsToReduceMotion() {
        let settings = OrthoclaseScorePopSettings(
            isEnabled: true,
            style: .bounce,
            durationSeconds: 0.7,
            popScale: 1.6,
            opacity: 0.85,
            minScoreDelta: 20,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPop(scoreDelta: 100, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.popScale, 1.0)
    }

    func testResolvedPopHandlesNonFiniteAndNegativeZeroScale() {
        let settings = OrthoclaseScorePopSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.42,
            popScale: 1.2,
            opacity: 0.9,
            minScoreDelta: 10,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPop(scoreDelta: 100, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.popScale, 2.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedPop(scoreDelta: 100, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.popScale, 1.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPop(scoreDelta: 100, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.popScale, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPop(scoreDelta: 100, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.popScale, 1.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("bad-json".utf8), forKey: OrthoclaseScorePopPreferences.storageKey)
        XCTAssertEqual(preferences.load(), OrthoclaseScorePopSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":50,"popScale":0.2,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: OrthoclaseScorePopPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, OrthoclaseScorePopSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.popScale, OrthoclaseScorePopSettings.minPopScale)
        XCTAssertEqual(loaded.opacity, OrthoclaseScorePopSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, OrthoclaseScorePopSettings.minAllowedScoreDelta)
    }
}
