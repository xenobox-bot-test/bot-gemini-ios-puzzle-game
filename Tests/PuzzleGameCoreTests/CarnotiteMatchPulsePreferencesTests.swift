import XCTest
@testable import PuzzleGameCore

final class CarnotiteMatchPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CarnotiteMatchPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CarnotiteMatchPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CarnotiteMatchPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CarnotiteMatchPulseSettings())

        let custom = CarnotiteMatchPulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.3,
            pulseWidth: 10.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CarnotiteMatchPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CarnotiteMatchPulseSettings(
            durationSeconds: .infinity,
            pulseWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CarnotiteMatchPulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.pulseWidth, CarnotiteMatchPulseSettings.minPulseWidth)
        XCTAssertEqual(extreme.pulseWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, CarnotiteMatchPulseSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CarnotiteMatchPulseSettings.maxAllowedComboCount)

        let nanValues = CarnotiteMatchPulseSettings(
            durationSeconds: .nan,
            pulseWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CarnotiteMatchPulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.pulseWidth, CarnotiteMatchPulseSettings.defaultPulseWidth)
        XCTAssertEqual(nanValues.opacity, CarnotiteMatchPulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CarnotiteMatchPulseSettings.minAllowedComboCount)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = CarnotiteMatchPulseSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CarnotiteMatchPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CarnotiteMatchPulseSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedPulse(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.pulseWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = CarnotiteMatchPulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 1.25,
            pulseWidth: 8.5,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.pulseWidth, 8.5)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CarnotiteMatchPulseSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.66,
            pulseWidth: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.pulseWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.pulseWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.pulseWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.pulseWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CarnotiteMatchPulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), CarnotiteMatchPulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"pulseWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CarnotiteMatchPulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, CarnotiteMatchPulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.pulseWidth, CarnotiteMatchPulseSettings.minPulseWidth)
        XCTAssertEqual(loaded.opacity, CarnotiteMatchPulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CarnotiteMatchPulseSettings.minAllowedComboCount)
    }
}
