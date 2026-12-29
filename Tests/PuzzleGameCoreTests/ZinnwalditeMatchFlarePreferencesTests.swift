import XCTest
@testable import PuzzleGameCore

final class ZinnwalditeMatchFlarePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZinnwalditeMatchFlarePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZinnwalditeMatchFlarePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZinnwalditeMatchFlarePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZinnwalditeMatchFlareSettings())

        let custom = ZinnwalditeMatchFlareSettings(
            isEnabled: true,
            style: .bronze,
            durationSeconds: 1.12,
            flareSpread: 7.6,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZinnwalditeMatchFlareSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZinnwalditeMatchFlareSettings(
            durationSeconds: .infinity,
            flareSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ZinnwalditeMatchFlareSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flareSpread, ZinnwalditeMatchFlareSettings.minFlareSpread)
        XCTAssertEqual(extreme.flareSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZinnwalditeMatchFlareSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ZinnwalditeMatchFlareSettings.maxAllowedComboCount)

        let nanValues = ZinnwalditeMatchFlareSettings(
            durationSeconds: .nan,
            flareSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ZinnwalditeMatchFlareSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flareSpread, ZinnwalditeMatchFlareSettings.defaultFlareSpread)
        XCTAssertEqual(nanValues.opacity, ZinnwalditeMatchFlareSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ZinnwalditeMatchFlareSettings.minAllowedComboCount)
    }

    func testResolvedFlareWhenDisabledOffOrBelowThreshold() {
        let disabled = ZinnwalditeMatchFlareSettings(isEnabled: false, style: .flare)
        XCTAssertFalse(disabled.resolvedFlare(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZinnwalditeMatchFlareSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlare(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ZinnwalditeMatchFlareSettings(isEnabled: true, style: .warm, minComboCount: 4)
        let belowPlan = settings.resolvedFlare(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.flareSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFlareAdaptsToReduceMotion() {
        let settings = ZinnwalditeMatchFlareSettings(
            isEnabled: true,
            style: .bronze,
            durationSeconds: 1.16,
            flareSpread: 7.4,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlare(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .warm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flareSpread, 7.4)
    }

    func testResolvedFlareHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ZinnwalditeMatchFlareSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.51,
            flareSpread: 6.0,
            opacity: 0.85,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.flareSpread, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.flareSpread, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.flareSpread, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.flareSpread, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ZinnwalditeMatchFlarePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZinnwalditeMatchFlareSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flare","durationSeconds":25,"flareSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZinnwalditeMatchFlarePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flare)
        XCTAssertEqual(loaded.durationSeconds, ZinnwalditeMatchFlareSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flareSpread, ZinnwalditeMatchFlareSettings.minFlareSpread)
        XCTAssertEqual(loaded.opacity, ZinnwalditeMatchFlareSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ZinnwalditeMatchFlareSettings.minAllowedComboCount)
    }
}
