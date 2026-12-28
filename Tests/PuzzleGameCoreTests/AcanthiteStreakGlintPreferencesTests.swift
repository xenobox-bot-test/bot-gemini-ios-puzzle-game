import XCTest
@testable import PuzzleGameCore

final class AcanthiteStreakGlintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AcanthiteStreakGlintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AcanthiteStreakGlintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AcanthiteStreakGlintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AcanthiteStreakGlintSettings())

        let custom = AcanthiteStreakGlintSettings(
            isEnabled: true,
            style: .flash,
            durationSeconds: 1.4,
            glintWidth: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AcanthiteStreakGlintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AcanthiteStreakGlintSettings(
            durationSeconds: .infinity,
            glintWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AcanthiteStreakGlintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glintWidth, AcanthiteStreakGlintSettings.minGlintWidth)
        XCTAssertEqual(extreme.glintWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, AcanthiteStreakGlintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AcanthiteStreakGlintSettings.maxAllowedComboCount)

        let nanValues = AcanthiteStreakGlintSettings(
            durationSeconds: .nan,
            glintWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AcanthiteStreakGlintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glintWidth, AcanthiteStreakGlintSettings.defaultGlintWidth)
        XCTAssertEqual(nanValues.opacity, AcanthiteStreakGlintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AcanthiteStreakGlintSettings.minAllowedComboCount)
    }

    func testResolvedGlintWhenDisabledOffOrBelowThreshold() {
        let disabled = AcanthiteStreakGlintSettings(isEnabled: false, style: .sharp)
        XCTAssertFalse(disabled.resolvedGlint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AcanthiteStreakGlintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AcanthiteStreakGlintSettings(isEnabled: true, style: .fine, minComboCount: 4)
        let belowPlan = settings.resolvedGlint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glintWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlintAdaptsToReduceMotion() {
        let settings = AcanthiteStreakGlintSettings(
            isEnabled: true,
            style: .flash,
            durationSeconds: 1.2,
            glintWidth: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .fine)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glintWidth, 4.0)
    }

    func testResolvedGlintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AcanthiteStreakGlintSettings(
            isEnabled: true,
            style: .sharp,
            durationSeconds: 0.68,
            glintWidth: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glintWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glintWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glintWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glintWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AcanthiteStreakGlintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AcanthiteStreakGlintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sharp","durationSeconds":25,"glintWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AcanthiteStreakGlintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sharp)
        XCTAssertEqual(loaded.durationSeconds, AcanthiteStreakGlintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glintWidth, AcanthiteStreakGlintSettings.minGlintWidth)
        XCTAssertEqual(loaded.opacity, AcanthiteStreakGlintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AcanthiteStreakGlintSettings.minAllowedComboCount)
    }
}
