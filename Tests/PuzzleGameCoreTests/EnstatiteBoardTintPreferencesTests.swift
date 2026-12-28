import XCTest
@testable import PuzzleGameCore

final class EnstatiteBoardTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: EnstatiteBoardTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "EnstatiteBoardTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = EnstatiteBoardTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), EnstatiteBoardTintSettings())

        let custom = EnstatiteBoardTintSettings(
            isEnabled: true,
            style: .cool,
            durationSeconds: 1.0,
            intensity: 0.65,
            opacity: 0.88,
            minMoveCount: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), EnstatiteBoardTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = EnstatiteBoardTintSettings(
            durationSeconds: .infinity,
            intensity: -0.0,
            opacity: -.infinity,
            minMoveCount: 500
        )
        XCTAssertEqual(extreme.durationSeconds, EnstatiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.intensity, EnstatiteBoardTintSettings.minIntensity)
        XCTAssertEqual(extreme.intensity.sign, .plus)
        XCTAssertEqual(extreme.opacity, EnstatiteBoardTintSettings.minOpacity)
        XCTAssertEqual(extreme.minMoveCount, EnstatiteBoardTintSettings.maxAllowedMoveCount)

        let nanValues = EnstatiteBoardTintSettings(
            durationSeconds: .nan,
            intensity: .nan,
            opacity: .nan,
            minMoveCount: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, EnstatiteBoardTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.intensity, EnstatiteBoardTintSettings.defaultIntensity)
        XCTAssertEqual(nanValues.opacity, EnstatiteBoardTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMoveCount, EnstatiteBoardTintSettings.minAllowedMoveCount)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = EnstatiteBoardTintSettings(isEnabled: false, style: .warmth)
        XCTAssertFalse(disabled.resolvedTint(moveCount: 10, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = EnstatiteBoardTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(moveCount: 10, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = EnstatiteBoardTintSettings(isEnabled: true, style: .slate, minMoveCount: 15)
        let belowPlan = settings.resolvedTint(moveCount: 5, intensityScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = EnstatiteBoardTintSettings(
            isEnabled: true,
            style: .cool,
            durationSeconds: 0.9,
            intensity: 0.7,
            opacity: 0.85,
            minMoveCount: 5,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(moveCount: 8, intensityScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .slate)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.intensity, 0.0)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = EnstatiteBoardTintSettings(
            isEnabled: true,
            style: .warmth,
            durationSeconds: 0.6,
            intensity: 0.4,
            opacity: 0.72,
            minMoveCount: 5,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(moveCount: 6, intensityScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.intensity, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(moveCount: 6, intensityScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.intensity, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(moveCount: 6, intensityScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.intensity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(moveCount: 6, intensityScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.intensity, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: EnstatiteBoardTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), EnstatiteBoardTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"warmth","durationSeconds":99,"intensity":-1,"opacity":4,"minMoveCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: EnstatiteBoardTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .warmth)
        XCTAssertEqual(loaded.durationSeconds, EnstatiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.intensity, EnstatiteBoardTintSettings.minIntensity)
        XCTAssertEqual(loaded.opacity, EnstatiteBoardTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minMoveCount, EnstatiteBoardTintSettings.minAllowedMoveCount)
    }
}
