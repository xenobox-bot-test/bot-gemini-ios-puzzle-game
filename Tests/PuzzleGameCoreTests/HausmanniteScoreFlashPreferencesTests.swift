import XCTest
@testable import PuzzleGameCore

final class HausmanniteScoreFlashPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HausmanniteScoreFlashPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HausmanniteScoreFlashPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HausmanniteScoreFlashPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HausmanniteScoreFlashSettings())

        let custom = HausmanniteScoreFlashSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.3,
            flashIntensity: 0.85,
            opacity: 0.92,
            minScoreDelta: 120,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HausmanniteScoreFlashSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HausmanniteScoreFlashSettings(
            durationSeconds: .infinity,
            flashIntensity: -0.0,
            opacity: -.infinity,
            minScoreDelta: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, HausmanniteScoreFlashSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flashIntensity, HausmanniteScoreFlashSettings.minFlashIntensity)
        XCTAssertEqual(extreme.flashIntensity.sign, .plus)
        XCTAssertEqual(extreme.opacity, HausmanniteScoreFlashSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, HausmanniteScoreFlashSettings.maxAllowedScoreDelta)

        let nanValues = HausmanniteScoreFlashSettings(
            durationSeconds: .nan,
            flashIntensity: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, HausmanniteScoreFlashSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flashIntensity, HausmanniteScoreFlashSettings.defaultFlashIntensity)
        XCTAssertEqual(nanValues.opacity, HausmanniteScoreFlashSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, HausmanniteScoreFlashSettings.minAllowedScoreDelta)
    }

    func testResolvedFlashWhenDisabledOffOrBelowThreshold() {
        let disabled = HausmanniteScoreFlashSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedFlash(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HausmanniteScoreFlashSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlash(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HausmanniteScoreFlashSettings(isEnabled: true, style: .subtle, minScoreDelta: 100)
        let belowPlan = settings.resolvedFlash(scoreDelta: 40, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.flashIntensity.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFlashAdaptsToReduceMotion() {
        let settings = HausmanniteScoreFlashSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.5,
            flashIntensity: 0.8,
            opacity: 0.85,
            minScoreDelta: 20,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlash(scoreDelta: 150, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flashIntensity, 0.8)
    }

    func testResolvedFlashHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HausmanniteScoreFlashSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.56,
            flashIntensity: 0.4,
            opacity: 0.78,
            minScoreDelta: 20,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlash(scoreDelta: 100, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.flashIntensity, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlash(scoreDelta: 100, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.flashIntensity, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedFlash(scoreDelta: 100, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.flashIntensity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlash(scoreDelta: 100, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.flashIntensity, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: HausmanniteScoreFlashPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HausmanniteScoreFlashSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"flashIntensity":0.01,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HausmanniteScoreFlashPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, HausmanniteScoreFlashSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flashIntensity, HausmanniteScoreFlashSettings.minFlashIntensity)
        XCTAssertEqual(loaded.opacity, HausmanniteScoreFlashSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, HausmanniteScoreFlashSettings.minAllowedScoreDelta)
    }
}
