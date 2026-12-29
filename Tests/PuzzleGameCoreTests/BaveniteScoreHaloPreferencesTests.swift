import XCTest
@testable import PuzzleGameCore

final class BaveniteScoreHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BaveniteScoreHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BaveniteScoreHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BaveniteScoreHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BaveniteScoreHaloSettings())

        let custom = BaveniteScoreHaloSettings(
            isEnabled: true,
            style: .quartz,
            durationSeconds: 1.14,
            haloRadius: 8.4,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BaveniteScoreHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BaveniteScoreHaloSettings(
            durationSeconds: .infinity,
            haloRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BaveniteScoreHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.haloRadius, BaveniteScoreHaloSettings.minHaloRadius)
        XCTAssertEqual(extreme.haloRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, BaveniteScoreHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BaveniteScoreHaloSettings.maxAllowedComboCount)

        let nanValues = BaveniteScoreHaloSettings(
            durationSeconds: .nan,
            haloRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BaveniteScoreHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.haloRadius, BaveniteScoreHaloSettings.defaultHaloRadius)
        XCTAssertEqual(nanValues.opacity, BaveniteScoreHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BaveniteScoreHaloSettings.minAllowedComboCount)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = BaveniteScoreHaloSettings(isEnabled: false, style: .halo)
        XCTAssertFalse(disabled.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BaveniteScoreHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BaveniteScoreHaloSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedHalo(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.haloRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = BaveniteScoreHaloSettings(
            isEnabled: true,
            style: .quartz,
            durationSeconds: 1.2,
            haloRadius: 7.8,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.haloRadius, 7.8)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BaveniteScoreHaloSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.52,
            haloRadius: 6.2,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.haloRadius, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.haloRadius, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.haloRadius, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.haloRadius, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BaveniteScoreHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BaveniteScoreHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"halo","durationSeconds":25,"haloRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BaveniteScoreHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .halo)
        XCTAssertEqual(loaded.durationSeconds, BaveniteScoreHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.haloRadius, BaveniteScoreHaloSettings.minHaloRadius)
        XCTAssertEqual(loaded.opacity, BaveniteScoreHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BaveniteScoreHaloSettings.minAllowedComboCount)
    }
}
