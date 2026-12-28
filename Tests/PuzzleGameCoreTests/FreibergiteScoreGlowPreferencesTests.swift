import XCTest
@testable import PuzzleGameCore

final class FreibergiteScoreGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: FreibergiteScoreGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "FreibergiteScoreGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = FreibergiteScoreGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), FreibergiteScoreGlowSettings())

        let custom = FreibergiteScoreGlowSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 1.4,
            glowSpread: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), FreibergiteScoreGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = FreibergiteScoreGlowSettings(
            durationSeconds: .infinity,
            glowSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, FreibergiteScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowSpread, FreibergiteScoreGlowSettings.minGlowSpread)
        XCTAssertEqual(extreme.glowSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, FreibergiteScoreGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, FreibergiteScoreGlowSettings.maxAllowedComboCount)

        let nanValues = FreibergiteScoreGlowSettings(
            durationSeconds: .nan,
            glowSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, FreibergiteScoreGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowSpread, FreibergiteScoreGlowSettings.defaultGlowSpread)
        XCTAssertEqual(nanValues.opacity, FreibergiteScoreGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, FreibergiteScoreGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = FreibergiteScoreGlowSettings(isEnabled: false, style: .vivid)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = FreibergiteScoreGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = FreibergiteScoreGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = FreibergiteScoreGlowSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 1.2,
            glowSpread: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowSpread, 4.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = FreibergiteScoreGlowSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 0.68,
            glowSpread: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowSpread, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowSpread, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowSpread, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowSpread, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: FreibergiteScoreGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), FreibergiteScoreGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"vivid","durationSeconds":25,"glowSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: FreibergiteScoreGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .vivid)
        XCTAssertEqual(loaded.durationSeconds, FreibergiteScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowSpread, FreibergiteScoreGlowSettings.minGlowSpread)
        XCTAssertEqual(loaded.opacity, FreibergiteScoreGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, FreibergiteScoreGlowSettings.minAllowedComboCount)
    }
}
