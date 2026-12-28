import XCTest
@testable import PuzzleGameCore

final class IddingsiteComboFadePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: IddingsiteComboFadePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "IddingsiteComboFadePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = IddingsiteComboFadePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), IddingsiteComboFadeSettings())

        let custom = IddingsiteComboFadeSettings(
            isEnabled: true,
            style: .drift,
            durationSeconds: 0.9,
            decayRate: 0.72,
            opacity: 0.9,
            minComboLength: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), IddingsiteComboFadeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = IddingsiteComboFadeSettings(
            durationSeconds: .infinity,
            decayRate: -0.0,
            opacity: -.infinity,
            minComboLength: 99
        )
        XCTAssertEqual(extreme.durationSeconds, IddingsiteComboFadeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.decayRate, IddingsiteComboFadeSettings.minDecayRate)
        XCTAssertEqual(extreme.decayRate.sign, .plus)
        XCTAssertEqual(extreme.opacity, IddingsiteComboFadeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboLength, IddingsiteComboFadeSettings.maxAllowedComboLength)

        let nanValues = IddingsiteComboFadeSettings(
            durationSeconds: .nan,
            decayRate: .nan,
            opacity: .nan,
            minComboLength: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, IddingsiteComboFadeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.decayRate, IddingsiteComboFadeSettings.defaultDecayRate)
        XCTAssertEqual(nanValues.opacity, IddingsiteComboFadeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboLength, IddingsiteComboFadeSettings.minAllowedComboLength)
    }

    func testResolvedFadeWhenDisabledOffOrBelowThreshold() {
        let disabled = IddingsiteComboFadeSettings(isEnabled: false, style: .taper)
        XCTAssertFalse(disabled.resolvedFade(comboLength: 4, decayScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = IddingsiteComboFadeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFade(comboLength: 4, decayScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = IddingsiteComboFadeSettings(isEnabled: true, style: .rust, minComboLength: 6)
        let belowPlan = settings.resolvedFade(comboLength: 3, decayScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFadeAdaptsToReduceMotion() {
        let settings = IddingsiteComboFadeSettings(
            isEnabled: true,
            style: .drift,
            durationSeconds: 0.8,
            decayRate: 0.7,
            opacity: 0.85,
            minComboLength: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFade(comboLength: 4, decayScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .rust)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.decayRate, 0.0)
    }

    func testResolvedFadeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = IddingsiteComboFadeSettings(
            isEnabled: true,
            style: .taper,
            durationSeconds: 0.52,
            decayRate: 0.4,
            opacity: 0.78,
            minComboLength: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFade(comboLength: 3, decayScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.decayRate, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedFade(comboLength: 3, decayScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.decayRate, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedFade(comboLength: 3, decayScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.decayRate, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFade(comboLength: 3, decayScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.decayRate, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: IddingsiteComboFadePreferences.storageKey)
        XCTAssertEqual(preferences.load(), IddingsiteComboFadeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"taper","durationSeconds":99,"decayRate":-1,"opacity":4,"minComboLength":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: IddingsiteComboFadePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .taper)
        XCTAssertEqual(loaded.durationSeconds, IddingsiteComboFadeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.decayRate, IddingsiteComboFadeSettings.minDecayRate)
        XCTAssertEqual(loaded.opacity, IddingsiteComboFadeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboLength, IddingsiteComboFadeSettings.minAllowedComboLength)
    }
}
