import XCTest
@testable import PuzzleGameCore

final class PentlanditeTileTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PentlanditeTileTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PentlanditeTileTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PentlanditeTileTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PentlanditeTileTintSettings())

        let custom = PentlanditeTileTintSettings(
            isEnabled: true,
            style: .nickel,
            durationSeconds: 1.02,
            tintStrength: 8.0,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PentlanditeTileTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PentlanditeTileTintSettings(
            durationSeconds: .infinity,
            tintStrength: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PentlanditeTileTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tintStrength, PentlanditeTileTintSettings.minTintStrength)
        XCTAssertEqual(extreme.tintStrength.sign, .plus)
        XCTAssertEqual(extreme.opacity, PentlanditeTileTintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PentlanditeTileTintSettings.maxAllowedComboCount)

        let nanValues = PentlanditeTileTintSettings(
            durationSeconds: .nan,
            tintStrength: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PentlanditeTileTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tintStrength, PentlanditeTileTintSettings.defaultTintStrength)
        XCTAssertEqual(nanValues.opacity, PentlanditeTileTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PentlanditeTileTintSettings.minAllowedComboCount)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = PentlanditeTileTintSettings(isEnabled: false, style: .tint)
        XCTAssertFalse(disabled.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PentlanditeTileTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PentlanditeTileTintSettings(isEnabled: true, style: .pale, minComboCount: 4)
        let belowPlan = settings.resolvedTint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tintStrength.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = PentlanditeTileTintSettings(
            isEnabled: true,
            style: .nickel,
            durationSeconds: 1.06,
            tintStrength: 7.0,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .pale)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tintStrength, 7.0)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PentlanditeTileTintSettings(
            isEnabled: true,
            style: .tint,
            durationSeconds: 0.48,
            tintStrength: 5.2,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tintStrength, 10.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tintStrength, 2.6, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tintStrength, 5.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tintStrength, 2.6, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PentlanditeTileTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PentlanditeTileTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"tint","durationSeconds":25,"tintStrength":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PentlanditeTileTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .tint)
        XCTAssertEqual(loaded.durationSeconds, PentlanditeTileTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tintStrength, PentlanditeTileTintSettings.minTintStrength)
        XCTAssertEqual(loaded.opacity, PentlanditeTileTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PentlanditeTileTintSettings.minAllowedComboCount)
    }
}
