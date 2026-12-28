import XCTest
@testable import PuzzleGameCore

final class CopaliteBoardTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CopaliteBoardTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CopaliteBoardTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CopaliteBoardTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CopaliteBoardTintSettings())

        let custom = CopaliteBoardTintSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 0.96,
            tintStrength: 7.4,
            opacity: 0.86,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CopaliteBoardTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CopaliteBoardTintSettings(
            durationSeconds: .infinity,
            tintStrength: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CopaliteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tintStrength, CopaliteBoardTintSettings.minTintStrength)
        XCTAssertEqual(extreme.tintStrength.sign, .plus)
        XCTAssertEqual(extreme.opacity, CopaliteBoardTintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CopaliteBoardTintSettings.maxAllowedComboCount)

        let nanValues = CopaliteBoardTintSettings(
            durationSeconds: .nan,
            tintStrength: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CopaliteBoardTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tintStrength, CopaliteBoardTintSettings.defaultTintStrength)
        XCTAssertEqual(nanValues.opacity, CopaliteBoardTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CopaliteBoardTintSettings.minAllowedComboCount)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = CopaliteBoardTintSettings(isEnabled: false, style: .tint)
        XCTAssertFalse(disabled.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CopaliteBoardTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CopaliteBoardTintSettings(isEnabled: true, style: .warm, minComboCount: 4)
        let belowPlan = settings.resolvedTint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tintStrength.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = CopaliteBoardTintSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.02,
            tintStrength: 6.8,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .warm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tintStrength, 6.8)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CopaliteBoardTintSettings(
            isEnabled: true,
            style: .tint,
            durationSeconds: 0.44,
            tintStrength: 4.8,
            opacity: 0.76,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tintStrength, 9.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tintStrength, 2.4, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tintStrength, 4.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tintStrength, 2.4, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CopaliteBoardTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CopaliteBoardTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"tint","durationSeconds":25,"tintStrength":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CopaliteBoardTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .tint)
        XCTAssertEqual(loaded.durationSeconds, CopaliteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tintStrength, CopaliteBoardTintSettings.minTintStrength)
        XCTAssertEqual(loaded.opacity, CopaliteBoardTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CopaliteBoardTintSettings.minAllowedComboCount)
    }
}
