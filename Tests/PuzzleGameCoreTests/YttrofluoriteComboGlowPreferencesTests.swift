import XCTest
@testable import PuzzleGameCore

final class YttrofluoriteComboGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: YttrofluoriteComboGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "YttrofluoriteComboGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = YttrofluoriteComboGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), YttrofluoriteComboGlowSettings())

        let custom = YttrofluoriteComboGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.2,
            glowSpread: 11.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), YttrofluoriteComboGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = YttrofluoriteComboGlowSettings(
            durationSeconds: .infinity,
            glowSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, YttrofluoriteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowSpread, YttrofluoriteComboGlowSettings.minGlowSpread)
        XCTAssertEqual(extreme.glowSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, YttrofluoriteComboGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, YttrofluoriteComboGlowSettings.maxAllowedComboCount)

        let nanValues = YttrofluoriteComboGlowSettings(
            durationSeconds: .nan,
            glowSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, YttrofluoriteComboGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowSpread, YttrofluoriteComboGlowSettings.defaultGlowSpread)
        XCTAssertEqual(nanValues.opacity, YttrofluoriteComboGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, YttrofluoriteComboGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = YttrofluoriteComboGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = YttrofluoriteComboGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = YttrofluoriteComboGlowSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = YttrofluoriteComboGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.25,
            glowSpread: 10.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowSpread, 10.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = YttrofluoriteComboGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.62,
            glowSpread: 8.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowSpread, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowSpread, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowSpread, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowSpread, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: YttrofluoriteComboGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), YttrofluoriteComboGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: YttrofluoriteComboGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, YttrofluoriteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowSpread, YttrofluoriteComboGlowSettings.minGlowSpread)
        XCTAssertEqual(loaded.opacity, YttrofluoriteComboGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, YttrofluoriteComboGlowSettings.minAllowedComboCount)
    }
}
