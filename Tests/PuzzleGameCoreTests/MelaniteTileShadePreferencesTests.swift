import XCTest
@testable import PuzzleGameCore

final class MelaniteTileShadePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MelaniteTileShadePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MelaniteTileShadePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MelaniteTileShadePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MelaniteTileShadeSettings())

        let custom = MelaniteTileShadeSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.1,
            shadeDepth: 12.0,
            opacity: 0.9,
            minLevelNumber: 6,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MelaniteTileShadeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MelaniteTileShadeSettings(
            durationSeconds: .infinity,
            shadeDepth: -0.0,
            opacity: -.infinity,
            minLevelNumber: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, MelaniteTileShadeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.shadeDepth, MelaniteTileShadeSettings.minShadeDepth)
        XCTAssertEqual(extreme.shadeDepth.sign, .plus)
        XCTAssertEqual(extreme.opacity, MelaniteTileShadeSettings.minOpacity)
        XCTAssertEqual(extreme.minLevelNumber, MelaniteTileShadeSettings.maxAllowedLevelNumber)

        let nanValues = MelaniteTileShadeSettings(
            durationSeconds: .nan,
            shadeDepth: .nan,
            opacity: .nan,
            minLevelNumber: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MelaniteTileShadeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.shadeDepth, MelaniteTileShadeSettings.defaultShadeDepth)
        XCTAssertEqual(nanValues.opacity, MelaniteTileShadeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minLevelNumber, MelaniteTileShadeSettings.minAllowedLevelNumber)
    }

    func testResolvedShadeWhenDisabledOffOrBelowThreshold() {
        let disabled = MelaniteTileShadeSettings(isEnabled: false, style: .slate)
        XCTAssertFalse(disabled.resolvedShade(levelNumber: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MelaniteTileShadeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedShade(levelNumber: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MelaniteTileShadeSettings(isEnabled: true, style: .soft, minLevelNumber: 5)
        let belowPlan = settings.resolvedShade(levelNumber: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.shadeDepth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedShadeAdaptsToReduceMotion() {
        let settings = MelaniteTileShadeSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.4,
            shadeDepth: 10.0,
            opacity: 0.8,
            minLevelNumber: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedShade(levelNumber: 6, scaleMultiplier: 1.8, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.shadeDepth, 10.0)
    }

    func testResolvedShadeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MelaniteTileShadeSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 0.52,
            shadeDepth: 8.0,
            opacity: 0.68,
            minLevelNumber: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedShade(levelNumber: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.shadeDepth, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedShade(levelNumber: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.shadeDepth, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedShade(levelNumber: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.shadeDepth, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedShade(levelNumber: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.shadeDepth, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MelaniteTileShadePreferences.storageKey)
        XCTAssertEqual(preferences.load(), MelaniteTileShadeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"slate","durationSeconds":20,"shadeDepth":0.2,"opacity":4,"minLevelNumber":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MelaniteTileShadePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .slate)
        XCTAssertEqual(loaded.durationSeconds, MelaniteTileShadeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.shadeDepth, MelaniteTileShadeSettings.minShadeDepth)
        XCTAssertEqual(loaded.opacity, MelaniteTileShadeSettings.maxOpacity)
        XCTAssertEqual(loaded.minLevelNumber, MelaniteTileShadeSettings.minAllowedLevelNumber)
    }
}
