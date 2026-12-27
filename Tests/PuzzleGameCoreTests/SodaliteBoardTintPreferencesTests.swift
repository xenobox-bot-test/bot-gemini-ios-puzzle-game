import XCTest
@testable import PuzzleGameCore

final class SodaliteBoardTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SodaliteBoardTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SodaliteBoardTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SodaliteBoardTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SodaliteBoardTintSettings())

        let custom = SodaliteBoardTintSettings(
            isEnabled: true,
            style: .velvet,
            durationSeconds: 1.0,
            saturation: 0.7,
            opacity: 0.8,
            minStageIndex: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SodaliteBoardTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SodaliteBoardTintSettings(
            durationSeconds: .infinity,
            saturation: -0.0,
            opacity: -.infinity,
            minStageIndex: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SodaliteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.saturation, SodaliteBoardTintSettings.minSaturation)
        XCTAssertEqual(extreme.saturation.sign, .plus)
        XCTAssertEqual(extreme.opacity, SodaliteBoardTintSettings.minOpacity)
        XCTAssertEqual(extreme.minStageIndex, SodaliteBoardTintSettings.maxAllowedStageIndex)

        let nanValues = SodaliteBoardTintSettings(
            durationSeconds: .nan,
            saturation: .nan,
            opacity: .nan,
            minStageIndex: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SodaliteBoardTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.saturation, SodaliteBoardTintSettings.defaultSaturation)
        XCTAssertEqual(nanValues.opacity, SodaliteBoardTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minStageIndex, SodaliteBoardTintSettings.minAllowedStageIndex)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = SodaliteBoardTintSettings(isEnabled: false, style: .dusk)
        XCTAssertFalse(disabled.resolvedTint(stageIndex: 10, saturationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SodaliteBoardTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(stageIndex: 10, saturationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SodaliteBoardTintSettings(isEnabled: true, style: .slate, minStageIndex: 5)
        let belowPlan = settings.resolvedTint(stageIndex: 2, saturationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = SodaliteBoardTintSettings(
            isEnabled: true,
            style: .velvet,
            durationSeconds: 0.9,
            saturation: 0.5,
            opacity: 0.72,
            minStageIndex: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(stageIndex: 3, saturationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .slate)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.saturation, 0.5, accuracy: 0.001)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SodaliteBoardTintSettings(
            isEnabled: true,
            style: .dusk,
            durationSeconds: 0.6,
            saturation: 0.4,
            opacity: 0.55,
            minStageIndex: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(stageIndex: 2, saturationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.saturation, 0.8, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(stageIndex: 2, saturationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.saturation, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(stageIndex: 2, saturationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.saturation, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: SodaliteBoardTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SodaliteBoardTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"dusk","durationSeconds":99,"saturation":-1,"opacity":4,"minStageIndex":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SodaliteBoardTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .dusk)
        XCTAssertEqual(loaded.durationSeconds, SodaliteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.saturation, SodaliteBoardTintSettings.minSaturation)
        XCTAssertEqual(loaded.opacity, SodaliteBoardTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minStageIndex, SodaliteBoardTintSettings.minAllowedStageIndex)
    }
}
