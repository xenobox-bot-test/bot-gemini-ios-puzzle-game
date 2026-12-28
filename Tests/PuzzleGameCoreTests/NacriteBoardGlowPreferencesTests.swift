import XCTest
@testable import PuzzleGameCore

final class NacriteBoardGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: NacriteBoardGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "NacriteBoardGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = NacriteBoardGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), NacriteBoardGlowSettings())

        let custom = NacriteBoardGlowSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 0.98,
            glowSpread: 7.6,
            opacity: 0.86,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), NacriteBoardGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = NacriteBoardGlowSettings(
            durationSeconds: .infinity,
            glowSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, NacriteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowSpread, NacriteBoardGlowSettings.minGlowSpread)
        XCTAssertEqual(extreme.glowSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, NacriteBoardGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, NacriteBoardGlowSettings.maxAllowedComboCount)

        let nanValues = NacriteBoardGlowSettings(
            durationSeconds: .nan,
            glowSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, NacriteBoardGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowSpread, NacriteBoardGlowSettings.defaultGlowSpread)
        XCTAssertEqual(nanValues.opacity, NacriteBoardGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, NacriteBoardGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = NacriteBoardGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = NacriteBoardGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = NacriteBoardGlowSettings(isEnabled: true, style: .matte, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = NacriteBoardGlowSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 1.02,
            glowSpread: 6.8,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .matte)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowSpread, 6.8)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = NacriteBoardGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.46,
            glowSpread: 5.0,
            opacity: 0.76,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowSpread, 10.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowSpread, 2.5, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowSpread, 5.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowSpread, 2.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: NacriteBoardGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), NacriteBoardGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: NacriteBoardGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, NacriteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowSpread, NacriteBoardGlowSettings.minGlowSpread)
        XCTAssertEqual(loaded.opacity, NacriteBoardGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, NacriteBoardGlowSettings.minAllowedComboCount)
    }
}
