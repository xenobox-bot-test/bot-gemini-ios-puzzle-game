import XCTest
@testable import PuzzleGameCore

final class AnalcimeComboHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AnalcimeComboHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AnalcimeComboHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AnalcimeComboHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AnalcimeComboHaloSettings())

        let custom = AnalcimeComboHaloSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.25,
            haloWidth: 9.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AnalcimeComboHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AnalcimeComboHaloSettings(
            durationSeconds: .infinity,
            haloWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AnalcimeComboHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.haloWidth, AnalcimeComboHaloSettings.minHaloWidth)
        XCTAssertEqual(extreme.haloWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, AnalcimeComboHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AnalcimeComboHaloSettings.maxAllowedComboCount)

        let nanValues = AnalcimeComboHaloSettings(
            durationSeconds: .nan,
            haloWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AnalcimeComboHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.haloWidth, AnalcimeComboHaloSettings.defaultHaloWidth)
        XCTAssertEqual(nanValues.opacity, AnalcimeComboHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AnalcimeComboHaloSettings.minAllowedComboCount)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = AnalcimeComboHaloSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AnalcimeComboHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AnalcimeComboHaloSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedHalo(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.haloWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = AnalcimeComboHaloSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.2,
            haloWidth: 8.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.haloWidth, 8.5)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AnalcimeComboHaloSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.62,
            haloWidth: 8.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.haloWidth, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.haloWidth, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.haloWidth, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.haloWidth, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AnalcimeComboHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AnalcimeComboHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":25,"haloWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AnalcimeComboHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, AnalcimeComboHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.haloWidth, AnalcimeComboHaloSettings.minHaloWidth)
        XCTAssertEqual(loaded.opacity, AnalcimeComboHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AnalcimeComboHaloSettings.minAllowedComboCount)
    }
}
