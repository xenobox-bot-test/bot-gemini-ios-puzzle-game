import XCTest
@testable import PuzzleGameCore

final class MarcasiteMatchTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MarcasiteMatchTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MarcasiteMatchTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MarcasiteMatchTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MarcasiteMatchTintSettings())

        let custom = MarcasiteMatchTintSettings(
            isEnabled: true,
            style: .brass,
            durationSeconds: 1.08,
            tintRadius: 8.6,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MarcasiteMatchTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MarcasiteMatchTintSettings(
            durationSeconds: .infinity,
            tintRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MarcasiteMatchTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tintRadius, MarcasiteMatchTintSettings.minTintRadius)
        XCTAssertEqual(extreme.tintRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, MarcasiteMatchTintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, MarcasiteMatchTintSettings.maxAllowedComboCount)

        let nanValues = MarcasiteMatchTintSettings(
            durationSeconds: .nan,
            tintRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MarcasiteMatchTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tintRadius, MarcasiteMatchTintSettings.defaultTintRadius)
        XCTAssertEqual(nanValues.opacity, MarcasiteMatchTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, MarcasiteMatchTintSettings.minAllowedComboCount)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = MarcasiteMatchTintSettings(isEnabled: false, style: .tint)
        XCTAssertFalse(disabled.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MarcasiteMatchTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MarcasiteMatchTintSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedTint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tintRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = MarcasiteMatchTintSettings(
            isEnabled: true,
            style: .brass,
            durationSeconds: 1.12,
            tintRadius: 7.4,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tintRadius, 7.4)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MarcasiteMatchTintSettings(
            isEnabled: true,
            style: .tint,
            durationSeconds: 0.52,
            tintRadius: 5.6,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tintRadius, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tintRadius, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tintRadius, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tintRadius, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MarcasiteMatchTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MarcasiteMatchTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"tint","durationSeconds":25,"tintRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MarcasiteMatchTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .tint)
        XCTAssertEqual(loaded.durationSeconds, MarcasiteMatchTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tintRadius, MarcasiteMatchTintSettings.minTintRadius)
        XCTAssertEqual(loaded.opacity, MarcasiteMatchTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, MarcasiteMatchTintSettings.minAllowedComboCount)
    }
}
