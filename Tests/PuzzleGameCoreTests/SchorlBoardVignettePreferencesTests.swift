import XCTest
@testable import PuzzleGameCore

final class SchorlBoardVignettePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SchorlBoardVignettePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SchorlBoardVignettePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SchorlBoardVignettePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SchorlBoardVignetteSettings())

        let custom = SchorlBoardVignetteSettings(
            isEnabled: true,
            style: .focus,
            durationSeconds: 1.4,
            vignetteSpread: 0.62,
            opacity: 0.72,
            minIntensityLevel: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SchorlBoardVignetteSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SchorlBoardVignetteSettings(
            durationSeconds: .infinity,
            vignetteSpread: -0.0,
            opacity: -.infinity,
            minIntensityLevel: 99
        )
        XCTAssertEqual(extreme.durationSeconds, SchorlBoardVignetteSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.vignetteSpread, SchorlBoardVignetteSettings.minVignetteSpread)
        XCTAssertEqual(extreme.vignetteSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, SchorlBoardVignetteSettings.minOpacity)
        XCTAssertEqual(extreme.minIntensityLevel, SchorlBoardVignetteSettings.maxAllowedIntensityLevel)

        let nanValues = SchorlBoardVignetteSettings(
            durationSeconds: .nan,
            vignetteSpread: .nan,
            opacity: .nan,
            minIntensityLevel: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SchorlBoardVignetteSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.vignetteSpread, SchorlBoardVignetteSettings.defaultVignetteSpread)
        XCTAssertEqual(nanValues.opacity, SchorlBoardVignetteSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIntensityLevel, SchorlBoardVignetteSettings.minAllowedIntensityLevel)
    }

    func testResolvedVignetteWhenDisabledOffOrBelowThreshold() {
        let disabled = SchorlBoardVignetteSettings(isEnabled: false, style: .soft)
        XCTAssertFalse(disabled.resolvedVignette(intensityLevel: 4, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SchorlBoardVignetteSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVignette(intensityLevel: 4, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SchorlBoardVignetteSettings(isEnabled: true, style: .light, minIntensityLevel: 6)
        let belowPlan = settings.resolvedVignette(intensityLevel: 2, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.vignetteSpread.sign, .plus)
    }

    func testResolvedVignetteAdaptsToReduceMotion() {
        let settings = SchorlBoardVignetteSettings(
            isEnabled: true,
            style: .focus,
            durationSeconds: 1.5,
            vignetteSpread: 0.45,
            opacity: 0.65,
            minIntensityLevel: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVignette(intensityLevel: 5, spreadScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.vignetteSpread, 0.45, accuracy: 0.001)
    }

    func testResolvedVignetteHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SchorlBoardVignetteSettings(
            isEnabled: true,
            style: .soft,
            durationSeconds: 0.85,
            vignetteSpread: 0.4,
            opacity: 0.52,
            minIntensityLevel: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVignette(intensityLevel: 3, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.vignetteSpread, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedVignette(intensityLevel: 3, spreadScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.vignetteSpread, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedVignette(intensityLevel: 3, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.vignetteSpread, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVignette(intensityLevel: 3, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.vignetteSpread, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SchorlBoardVignettePreferences.storageKey)
        XCTAssertEqual(preferences.load(), SchorlBoardVignetteSettings())

        let outOfRange = #"{"isEnabled":true,"style":"soft","durationSeconds":50,"vignetteSpread":-2,"opacity":4,"minIntensityLevel":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SchorlBoardVignettePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .soft)
        XCTAssertEqual(loaded.durationSeconds, SchorlBoardVignetteSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.vignetteSpread, SchorlBoardVignetteSettings.minVignetteSpread)
        XCTAssertEqual(loaded.opacity, SchorlBoardVignetteSettings.maxOpacity)
        XCTAssertEqual(loaded.minIntensityLevel, SchorlBoardVignetteSettings.minAllowedIntensityLevel)
    }
}
