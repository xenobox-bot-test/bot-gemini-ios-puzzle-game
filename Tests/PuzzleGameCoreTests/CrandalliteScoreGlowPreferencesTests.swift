import XCTest
@testable import PuzzleGameCore

final class CrandalliteScoreGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CrandalliteScoreGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CrandalliteScoreGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CrandalliteScoreGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CrandalliteScoreGlowSettings())

        let custom = CrandalliteScoreGlowSettings(
            isEnabled: true,
            style: .ivory,
            durationSeconds: 1.46,
            glowSpread: 9.6,
            opacity: 0.95,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CrandalliteScoreGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CrandalliteScoreGlowSettings(
            durationSeconds: .infinity,
            glowSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CrandalliteScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowSpread, CrandalliteScoreGlowSettings.minGlowSpread)
        XCTAssertEqual(extreme.glowSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, CrandalliteScoreGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CrandalliteScoreGlowSettings.maxAllowedComboCount)

        let nanValues = CrandalliteScoreGlowSettings(
            durationSeconds: .nan,
            glowSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CrandalliteScoreGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowSpread, CrandalliteScoreGlowSettings.defaultGlowSpread)
        XCTAssertEqual(nanValues.opacity, CrandalliteScoreGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CrandalliteScoreGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = CrandalliteScoreGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CrandalliteScoreGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CrandalliteScoreGlowSettings(isEnabled: true, style: .warm, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = CrandalliteScoreGlowSettings(
            isEnabled: true,
            style: .ivory,
            durationSeconds: 1.5,
            glowSpread: 8.8,
            opacity: 0.93,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .warm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowSpread, 8.8)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CrandalliteScoreGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.61,
            glowSpread: 6.8,
            opacity: 0.91,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowSpread, 13.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowSpread, 3.4, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowSpread, 6.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowSpread, 3.4, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CrandalliteScoreGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CrandalliteScoreGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CrandalliteScoreGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, CrandalliteScoreGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowSpread, CrandalliteScoreGlowSettings.minGlowSpread)
        XCTAssertEqual(loaded.opacity, CrandalliteScoreGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CrandalliteScoreGlowSettings.minAllowedComboCount)
    }
}
