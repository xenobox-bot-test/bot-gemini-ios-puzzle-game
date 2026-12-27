import XCTest
@testable import PuzzleGameCore

final class PietersiteScoreFlashPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PietersiteScoreFlashPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PietersiteScoreFlashPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PietersiteScoreFlashPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PietersiteScoreFlashSettings())

        let custom = PietersiteScoreFlashSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.75,
            spreadPoints: 24.0,
            opacity: 0.9,
            minScoreStep: 120,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PietersiteScoreFlashSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PietersiteScoreFlashSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            minScoreStep: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, PietersiteScoreFlashSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, 0.0)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, PietersiteScoreFlashSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreStep, PietersiteScoreFlashSettings.maxAllowedScoreStep)

        let nanValues = PietersiteScoreFlashSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            minScoreStep: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, PietersiteScoreFlashSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, PietersiteScoreFlashSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, PietersiteScoreFlashSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreStep, PietersiteScoreFlashSettings.minAllowedScoreStep)
    }

    func testResolvedFlashWhenDisabledOffOrBelowThreshold() {
        let disabled = PietersiteScoreFlashSettings(isEnabled: false, style: .gleam)
        XCTAssertFalse(disabled.resolvedFlash(scoreStep: 100, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PietersiteScoreFlashSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlash(scoreStep: 100, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PietersiteScoreFlashSettings(isEnabled: true, style: .pulse, minScoreStep: 80)
        let belowPlan = settings.resolvedFlash(scoreStep: 30, durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFlashAdaptsToReduceMotion() {
        let settings = PietersiteScoreFlashSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.6,
            spreadPoints: 20.0,
            opacity: 0.9,
            minScoreStep: 50,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlash(scoreStep: 100, durationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .pulse)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 0.0)
    }

    func testResolvedFlashHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PietersiteScoreFlashSettings(
            isEnabled: true,
            style: .gleam,
            durationSeconds: 0.5,
            spreadPoints: 16.0,
            opacity: 0.85,
            minScoreStep: 50,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlash(scoreStep: 100, durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.durationSeconds, 1.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlash(scoreStep: 100, durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.durationSeconds, 0.5, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlash(scoreStep: 100, durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.durationSeconds, 0.25, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: PietersiteScoreFlashPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PietersiteScoreFlashSettings())

        let outOfRange = #"{"isEnabled":true,"style":"gleam","durationSeconds":99,"spreadPoints":-10,"opacity":4,"minScoreStep":-20,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PietersiteScoreFlashPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .gleam)
        XCTAssertEqual(loaded.durationSeconds, PietersiteScoreFlashSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, PietersiteScoreFlashSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, PietersiteScoreFlashSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreStep, PietersiteScoreFlashSettings.minAllowedScoreStep)
    }
}
