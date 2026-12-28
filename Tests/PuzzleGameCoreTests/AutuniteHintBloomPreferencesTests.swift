import XCTest
@testable import PuzzleGameCore

final class AutuniteHintBloomPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AutuniteHintBloomPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AutuniteHintBloomPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AutuniteHintBloomPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AutuniteHintBloomSettings())

        let custom = AutuniteHintBloomSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.05,
            bloomSpread: 9.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AutuniteHintBloomSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AutuniteHintBloomSettings(
            durationSeconds: .infinity,
            bloomSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AutuniteHintBloomSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.bloomSpread, AutuniteHintBloomSettings.minBloomSpread)
        XCTAssertEqual(extreme.bloomSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, AutuniteHintBloomSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AutuniteHintBloomSettings.maxAllowedComboCount)

        let nanValues = AutuniteHintBloomSettings(
            durationSeconds: .nan,
            bloomSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AutuniteHintBloomSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.bloomSpread, AutuniteHintBloomSettings.defaultBloomSpread)
        XCTAssertEqual(nanValues.opacity, AutuniteHintBloomSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AutuniteHintBloomSettings.minAllowedComboCount)
    }

    func testResolvedBloomWhenDisabledOffOrBelowThreshold() {
        let disabled = AutuniteHintBloomSettings(isEnabled: false, style: .bloom)
        XCTAssertFalse(disabled.resolvedBloom(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AutuniteHintBloomSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBloom(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AutuniteHintBloomSettings(isEnabled: true, style: .faint, minComboCount: 4)
        let belowPlan = settings.resolvedBloom(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.bloomSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBloomAdaptsToReduceMotion() {
        let settings = AutuniteHintBloomSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.1,
            bloomSpread: 8.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBloom(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .faint)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.bloomSpread, 8.0)
    }

    func testResolvedBloomHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AutuniteHintBloomSettings(
            isEnabled: true,
            style: .bloom,
            durationSeconds: 0.52,
            bloomSpread: 6.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBloom(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.bloomSpread, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBloom(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.bloomSpread, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBloom(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.bloomSpread, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBloom(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.bloomSpread, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AutuniteHintBloomPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AutuniteHintBloomSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bloom","durationSeconds":25,"bloomSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AutuniteHintBloomPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bloom)
        XCTAssertEqual(loaded.durationSeconds, AutuniteHintBloomSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.bloomSpread, AutuniteHintBloomSettings.minBloomSpread)
        XCTAssertEqual(loaded.opacity, AutuniteHintBloomSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AutuniteHintBloomSettings.minAllowedComboCount)
    }
}
