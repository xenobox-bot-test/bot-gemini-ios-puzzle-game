import XCTest
@testable import PuzzleGameCore

final class EnargiteBoardTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: EnargiteBoardTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "EnargiteBoardTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = EnargiteBoardTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), EnargiteBoardTintSettings())

        let custom = EnargiteBoardTintSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.2,
            tintIntensity: 0.6,
            opacity: 0.9,
            minPauseSeconds: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), EnargiteBoardTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = EnargiteBoardTintSettings(
            durationSeconds: .infinity,
            tintIntensity: -0.0,
            opacity: -.infinity,
            minPauseSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, EnargiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tintIntensity, EnargiteBoardTintSettings.minTintIntensity)
        XCTAssertEqual(extreme.tintIntensity.sign, .plus)
        XCTAssertEqual(extreme.opacity, EnargiteBoardTintSettings.minOpacity)
        XCTAssertEqual(extreme.minPauseSeconds, EnargiteBoardTintSettings.maxAllowedPauseSeconds)

        let nanValues = EnargiteBoardTintSettings(
            durationSeconds: .nan,
            tintIntensity: .nan,
            opacity: .nan,
            minPauseSeconds: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, EnargiteBoardTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tintIntensity, EnargiteBoardTintSettings.defaultTintIntensity)
        XCTAssertEqual(nanValues.opacity, EnargiteBoardTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minPauseSeconds, EnargiteBoardTintSettings.minAllowedPauseSeconds)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = EnargiteBoardTintSettings(isEnabled: false, style: .slate)
        XCTAssertFalse(disabled.resolvedTint(pauseSeconds: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = EnargiteBoardTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(pauseSeconds: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = EnargiteBoardTintSettings(isEnabled: true, style: .cool, minPauseSeconds: 4)
        let belowPlan = settings.resolvedTint(pauseSeconds: 1, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tintIntensity.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = EnargiteBoardTintSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.4,
            tintIntensity: 0.5,
            opacity: 0.85,
            minPauseSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(pauseSeconds: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .cool)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tintIntensity, 0.5)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = EnargiteBoardTintSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 0.6,
            tintIntensity: 0.4,
            opacity: 0.7,
            minPauseSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(pauseSeconds: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tintIntensity, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(pauseSeconds: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tintIntensity, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(pauseSeconds: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tintIntensity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(pauseSeconds: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tintIntensity, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: EnargiteBoardTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), EnargiteBoardTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"slate","durationSeconds":25,"tintIntensity":0.01,"opacity":4,"minPauseSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: EnargiteBoardTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .slate)
        XCTAssertEqual(loaded.durationSeconds, EnargiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tintIntensity, EnargiteBoardTintSettings.minTintIntensity)
        XCTAssertEqual(loaded.opacity, EnargiteBoardTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minPauseSeconds, EnargiteBoardTintSettings.minAllowedPauseSeconds)
    }
}
