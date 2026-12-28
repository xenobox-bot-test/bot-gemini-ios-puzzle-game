import XCTest
@testable import PuzzleGameCore

final class ArgentiteComboLoomPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ArgentiteComboLoomPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ArgentiteComboLoomPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ArgentiteComboLoomPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ArgentiteComboLoomSettings())

        let custom = ArgentiteComboLoomSettings(
            isEnabled: true,
            style: .luminous,
            durationSeconds: 1.05,
            strandWidth: 7.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ArgentiteComboLoomSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ArgentiteComboLoomSettings(
            durationSeconds: .infinity,
            strandWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ArgentiteComboLoomSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.strandWidth, ArgentiteComboLoomSettings.minStrandWidth)
        XCTAssertEqual(extreme.strandWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, ArgentiteComboLoomSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ArgentiteComboLoomSettings.maxAllowedComboCount)

        let nanValues = ArgentiteComboLoomSettings(
            durationSeconds: .nan,
            strandWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ArgentiteComboLoomSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.strandWidth, ArgentiteComboLoomSettings.defaultStrandWidth)
        XCTAssertEqual(nanValues.opacity, ArgentiteComboLoomSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ArgentiteComboLoomSettings.minAllowedComboCount)
    }

    func testResolvedLoomWhenDisabledOffOrBelowThreshold() {
        let disabled = ArgentiteComboLoomSettings(isEnabled: false, style: .woven)
        XCTAssertFalse(disabled.resolvedLoom(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ArgentiteComboLoomSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedLoom(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ArgentiteComboLoomSettings(isEnabled: true, style: .fine, minComboCount: 4)
        let belowPlan = settings.resolvedLoom(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.strandWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedLoomAdaptsToReduceMotion() {
        let settings = ArgentiteComboLoomSettings(
            isEnabled: true,
            style: .luminous,
            durationSeconds: 1.1,
            strandWidth: 6.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedLoom(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .fine)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.strandWidth, 6.5)
    }

    func testResolvedLoomHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ArgentiteComboLoomSettings(
            isEnabled: true,
            style: .woven,
            durationSeconds: 0.54,
            strandWidth: 6.0,
            opacity: 0.76,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedLoom(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.strandWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedLoom(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.strandWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedLoom(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.strandWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedLoom(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.strandWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ArgentiteComboLoomPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ArgentiteComboLoomSettings())

        let outOfRange = #"{"isEnabled":true,"style":"woven","durationSeconds":25,"strandWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ArgentiteComboLoomPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .woven)
        XCTAssertEqual(loaded.durationSeconds, ArgentiteComboLoomSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.strandWidth, ArgentiteComboLoomSettings.minStrandWidth)
        XCTAssertEqual(loaded.opacity, ArgentiteComboLoomSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ArgentiteComboLoomSettings.minAllowedComboCount)
    }
}
