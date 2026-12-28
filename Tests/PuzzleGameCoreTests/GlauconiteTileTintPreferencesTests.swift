import XCTest
@testable import PuzzleGameCore

final class GlauconiteTileTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GlauconiteTileTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GlauconiteTileTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GlauconiteTileTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GlauconiteTileTintSettings())

        let custom = GlauconiteTileTintSettings(
            isEnabled: true,
            style: .sage,
            durationSeconds: 1.0,
            tintDepth: 7.8,
            opacity: 0.86,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GlauconiteTileTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GlauconiteTileTintSettings(
            durationSeconds: .infinity,
            tintDepth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, GlauconiteTileTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tintDepth, GlauconiteTileTintSettings.minTintDepth)
        XCTAssertEqual(extreme.tintDepth.sign, .plus)
        XCTAssertEqual(extreme.opacity, GlauconiteTileTintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, GlauconiteTileTintSettings.maxAllowedComboCount)

        let nanValues = GlauconiteTileTintSettings(
            durationSeconds: .nan,
            tintDepth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, GlauconiteTileTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tintDepth, GlauconiteTileTintSettings.defaultTintDepth)
        XCTAssertEqual(nanValues.opacity, GlauconiteTileTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, GlauconiteTileTintSettings.minAllowedComboCount)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = GlauconiteTileTintSettings(isEnabled: false, style: .tint)
        XCTAssertFalse(disabled.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GlauconiteTileTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GlauconiteTileTintSettings(isEnabled: true, style: .pale, minComboCount: 4)
        let belowPlan = settings.resolvedTint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tintDepth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = GlauconiteTileTintSettings(
            isEnabled: true,
            style: .sage,
            durationSeconds: 1.04,
            tintDepth: 6.8,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .pale)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tintDepth, 6.8)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GlauconiteTileTintSettings(
            isEnabled: true,
            style: .tint,
            durationSeconds: 0.46,
            tintDepth: 5.0,
            opacity: 0.76,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tintDepth, 10.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tintDepth, 2.5, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tintDepth, 5.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tintDepth, 2.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: GlauconiteTileTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), GlauconiteTileTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"tint","durationSeconds":25,"tintDepth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GlauconiteTileTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .tint)
        XCTAssertEqual(loaded.durationSeconds, GlauconiteTileTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tintDepth, GlauconiteTileTintSettings.minTintDepth)
        XCTAssertEqual(loaded.opacity, GlauconiteTileTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, GlauconiteTileTintSettings.minAllowedComboCount)
    }
}
