import XCTest
@testable import PuzzleGameCore

final class StanniteTileTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: StanniteTileTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "StanniteTileTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = StanniteTileTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), StanniteTileTintSettings())

        let custom = StanniteTileTintSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 1.4,
            tintStrength: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), StanniteTileTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = StanniteTileTintSettings(
            durationSeconds: .infinity,
            tintStrength: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, StanniteTileTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tintStrength, StanniteTileTintSettings.minTintStrength)
        XCTAssertEqual(extreme.tintStrength.sign, .plus)
        XCTAssertEqual(extreme.opacity, StanniteTileTintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, StanniteTileTintSettings.maxAllowedComboCount)

        let nanValues = StanniteTileTintSettings(
            durationSeconds: .nan,
            tintStrength: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, StanniteTileTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tintStrength, StanniteTileTintSettings.defaultTintStrength)
        XCTAssertEqual(nanValues.opacity, StanniteTileTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, StanniteTileTintSettings.minAllowedComboCount)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = StanniteTileTintSettings(isEnabled: false, style: .balanced)
        XCTAssertFalse(disabled.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = StanniteTileTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = StanniteTileTintSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedTint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tintStrength.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = StanniteTileTintSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 1.2,
            tintStrength: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tintStrength, 4.0)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = StanniteTileTintSettings(
            isEnabled: true,
            style: .balanced,
            durationSeconds: 0.68,
            tintStrength: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tintStrength, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tintStrength, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tintStrength, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tintStrength, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: StanniteTileTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), StanniteTileTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"balanced","durationSeconds":25,"tintStrength":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: StanniteTileTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .balanced)
        XCTAssertEqual(loaded.durationSeconds, StanniteTileTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tintStrength, StanniteTileTintSettings.minTintStrength)
        XCTAssertEqual(loaded.opacity, StanniteTileTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, StanniteTileTintSettings.minAllowedComboCount)
    }
}
