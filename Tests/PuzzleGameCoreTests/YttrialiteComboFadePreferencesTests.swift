import XCTest
@testable import PuzzleGameCore

final class YttrialiteComboFadePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: YttrialiteComboFadePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "YttrialiteComboFadePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = YttrialiteComboFadePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), YttrialiteComboFadeSettings())

        let custom = YttrialiteComboFadeSettings(
            isEnabled: true,
            style: .swift,
            durationSeconds: 0.8,
            tailRatio: 0.6,
            opacity: 0.88,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), YttrialiteComboFadeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = YttrialiteComboFadeSettings(
            durationSeconds: .infinity,
            tailRatio: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, YttrialiteComboFadeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tailRatio, YttrialiteComboFadeSettings.minTailRatio)
        XCTAssertEqual(extreme.tailRatio.sign, .plus)
        XCTAssertEqual(extreme.opacity, YttrialiteComboFadeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, YttrialiteComboFadeSettings.maxAllowedComboCount)

        let nanValues = YttrialiteComboFadeSettings(
            durationSeconds: .nan,
            tailRatio: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, YttrialiteComboFadeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tailRatio, YttrialiteComboFadeSettings.defaultTailRatio)
        XCTAssertEqual(nanValues.opacity, YttrialiteComboFadeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, YttrialiteComboFadeSettings.minAllowedComboCount)
    }

    func testResolvedFadeWhenDisabledOffOrBelowThreshold() {
        let disabled = YttrialiteComboFadeSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedFade(comboCount: 5, tailScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = YttrialiteComboFadeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFade(comboCount: 5, tailScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = YttrialiteComboFadeSettings(isEnabled: true, style: .smooth, minComboCount: 6)
        let belowPlan = settings.resolvedFade(comboCount: 3, tailScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFadeAdaptsToReduceMotion() {
        let settings = YttrialiteComboFadeSettings(
            isEnabled: true,
            style: .swift,
            durationSeconds: 0.7,
            tailRatio: 0.5,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFade(comboCount: 4, tailScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .smooth)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tailRatio, 0.0)
    }

    func testResolvedFadeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = YttrialiteComboFadeSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.52,
            tailRatio: 0.4,
            opacity: 0.72,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFade(comboCount: 4, tailScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tailRatio, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedFade(comboCount: 4, tailScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tailRatio, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedFade(comboCount: 4, tailScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tailRatio, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFade(comboCount: 4, tailScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tailRatio, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: YttrialiteComboFadePreferences.storageKey)
        XCTAssertEqual(preferences.load(), YttrialiteComboFadeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":99,"tailRatio":-10,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: YttrialiteComboFadePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, YttrialiteComboFadeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tailRatio, YttrialiteComboFadeSettings.minTailRatio)
        XCTAssertEqual(loaded.opacity, YttrialiteComboFadeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, YttrialiteComboFadeSettings.minAllowedComboCount)
    }
}
