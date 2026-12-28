import XCTest
@testable import PuzzleGameCore

final class XenotimeChainFlashPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: XenotimeChainFlashPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "XenotimeChainFlashPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = XenotimeChainFlashPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), XenotimeChainFlashSettings())

        let custom = XenotimeChainFlashSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.45,
            peakBrightness: 0.88,
            opacity: 0.9,
            minChainCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), XenotimeChainFlashSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = XenotimeChainFlashSettings(
            durationSeconds: .infinity,
            peakBrightness: -0.0,
            opacity: -.infinity,
            minChainCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, XenotimeChainFlashSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.peakBrightness, XenotimeChainFlashSettings.minPeakBrightness)
        XCTAssertEqual(extreme.peakBrightness.sign, .plus)
        XCTAssertEqual(extreme.opacity, XenotimeChainFlashSettings.minOpacity)
        XCTAssertEqual(extreme.minChainCount, XenotimeChainFlashSettings.maxAllowedChainCount)

        let nanValues = XenotimeChainFlashSettings(
            durationSeconds: .nan,
            peakBrightness: .nan,
            opacity: .nan,
            minChainCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, XenotimeChainFlashSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.peakBrightness, XenotimeChainFlashSettings.defaultPeakBrightness)
        XCTAssertEqual(nanValues.opacity, XenotimeChainFlashSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minChainCount, XenotimeChainFlashSettings.minAllowedChainCount)
    }

    func testResolvedFlashWhenDisabledOffOrBelowThreshold() {
        let disabled = XenotimeChainFlashSettings(isEnabled: false, style: .strobe)
        XCTAssertFalse(disabled.resolvedFlash(chainCount: 5, brightnessScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = XenotimeChainFlashSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlash(chainCount: 5, brightnessScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = XenotimeChainFlashSettings(isEnabled: true, style: .amber, minChainCount: 6)
        let belowPlan = settings.resolvedFlash(chainCount: 3, brightnessScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFlashAdaptsToReduceMotion() {
        let settings = XenotimeChainFlashSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.4,
            peakBrightness: 0.85,
            opacity: 0.82,
            minChainCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlash(chainCount: 3, brightnessScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .amber)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.peakBrightness, 0.0)
    }

    func testResolvedFlashHandlesNonFiniteAndNegativeZeroScale() {
        let settings = XenotimeChainFlashSettings(
            isEnabled: true,
            style: .strobe,
            durationSeconds: 0.26,
            peakBrightness: 0.4,
            opacity: 0.76,
            minChainCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlash(chainCount: 3, brightnessScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.peakBrightness, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlash(chainCount: 3, brightnessScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.peakBrightness, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedFlash(chainCount: 3, brightnessScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.peakBrightness, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlash(chainCount: 3, brightnessScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.peakBrightness, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: XenotimeChainFlashPreferences.storageKey)
        XCTAssertEqual(preferences.load(), XenotimeChainFlashSettings())

        let outOfRange = #"{"isEnabled":true,"style":"strobe","durationSeconds":99,"peakBrightness":-1,"opacity":4,"minChainCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: XenotimeChainFlashPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .strobe)
        XCTAssertEqual(loaded.durationSeconds, XenotimeChainFlashSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.peakBrightness, XenotimeChainFlashSettings.minPeakBrightness)
        XCTAssertEqual(loaded.opacity, XenotimeChainFlashSettings.maxOpacity)
        XCTAssertEqual(loaded.minChainCount, XenotimeChainFlashSettings.minAllowedChainCount)
    }
}
