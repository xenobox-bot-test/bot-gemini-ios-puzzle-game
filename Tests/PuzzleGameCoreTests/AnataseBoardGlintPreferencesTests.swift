import XCTest
@testable import PuzzleGameCore

final class AnataseBoardGlintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AnataseBoardGlintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AnataseBoardGlintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AnataseBoardGlintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AnataseBoardGlintSettings())

        let custom = AnataseBoardGlintSettings(
            isEnabled: true,
            style: .flash,
            durationSeconds: 1.15,
            glintSpread: 11.0,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AnataseBoardGlintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AnataseBoardGlintSettings(
            durationSeconds: .infinity,
            glintSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AnataseBoardGlintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glintSpread, AnataseBoardGlintSettings.minGlintSpread)
        XCTAssertEqual(extreme.glintSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, AnataseBoardGlintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AnataseBoardGlintSettings.maxAllowedComboCount)

        let nanValues = AnataseBoardGlintSettings(
            durationSeconds: .nan,
            glintSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AnataseBoardGlintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glintSpread, AnataseBoardGlintSettings.defaultGlintSpread)
        XCTAssertEqual(nanValues.opacity, AnataseBoardGlintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AnataseBoardGlintSettings.minAllowedComboCount)
    }

    func testResolvedGlintWhenDisabledOffOrBelowThreshold() {
        let disabled = AnataseBoardGlintSettings(isEnabled: false, style: .glint)
        XCTAssertFalse(disabled.resolvedGlint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AnataseBoardGlintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AnataseBoardGlintSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glintSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlintAdaptsToReduceMotion() {
        let settings = AnataseBoardGlintSettings(
            isEnabled: true,
            style: .flash,
            durationSeconds: 1.2,
            glintSpread: 9.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glintSpread, 9.5)
    }

    func testResolvedGlintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AnataseBoardGlintSettings(
            isEnabled: true,
            style: .glint,
            durationSeconds: 0.58,
            glintSpread: 8.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glintSpread, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glintSpread, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glintSpread, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glintSpread, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AnataseBoardGlintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AnataseBoardGlintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glint","durationSeconds":25,"glintSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AnataseBoardGlintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glint)
        XCTAssertEqual(loaded.durationSeconds, AnataseBoardGlintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glintSpread, AnataseBoardGlintSettings.minGlintSpread)
        XCTAssertEqual(loaded.opacity, AnataseBoardGlintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AnataseBoardGlintSettings.minAllowedComboCount)
    }
}
