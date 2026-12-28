import XCTest
@testable import PuzzleGameCore

final class IdaiteMatchGlintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: IdaiteMatchGlintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "IdaiteMatchGlintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = IdaiteMatchGlintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), IdaiteMatchGlintSettings())

        let custom = IdaiteMatchGlintSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.4,
            glintSpread: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), IdaiteMatchGlintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = IdaiteMatchGlintSettings(
            durationSeconds: .infinity,
            glintSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, IdaiteMatchGlintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glintSpread, IdaiteMatchGlintSettings.minGlintSpread)
        XCTAssertEqual(extreme.glintSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, IdaiteMatchGlintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, IdaiteMatchGlintSettings.maxAllowedComboCount)

        let nanValues = IdaiteMatchGlintSettings(
            durationSeconds: .nan,
            glintSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, IdaiteMatchGlintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glintSpread, IdaiteMatchGlintSettings.defaultGlintSpread)
        XCTAssertEqual(nanValues.opacity, IdaiteMatchGlintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, IdaiteMatchGlintSettings.minAllowedComboCount)
    }

    func testResolvedGlintWhenDisabledOffOrBelowThreshold() {
        let disabled = IdaiteMatchGlintSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedGlint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = IdaiteMatchGlintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = IdaiteMatchGlintSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glintSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlintAdaptsToReduceMotion() {
        let settings = IdaiteMatchGlintSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.2,
            glintSpread: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glintSpread, 4.0)
    }

    func testResolvedGlintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = IdaiteMatchGlintSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.68,
            glintSpread: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glintSpread, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glintSpread, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glintSpread, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glintSpread, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: IdaiteMatchGlintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), IdaiteMatchGlintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":25,"glintSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: IdaiteMatchGlintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, IdaiteMatchGlintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glintSpread, IdaiteMatchGlintSettings.minGlintSpread)
        XCTAssertEqual(loaded.opacity, IdaiteMatchGlintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, IdaiteMatchGlintSettings.minAllowedComboCount)
    }
}
