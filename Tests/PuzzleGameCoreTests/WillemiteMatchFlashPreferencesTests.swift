import XCTest
@testable import PuzzleGameCore

final class WillemiteMatchFlashPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: WillemiteMatchFlashPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "WillemiteMatchFlashPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = WillemiteMatchFlashPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), WillemiteMatchFlashSettings())

        let custom = WillemiteMatchFlashSettings(
            isEnabled: true,
            style: .bloom,
            durationSeconds: 0.45,
            flashIntensity: 0.85,
            opacity: 0.92,
            minMatchSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), WillemiteMatchFlashSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = WillemiteMatchFlashSettings(
            durationSeconds: .infinity,
            flashIntensity: -0.0,
            opacity: -.infinity,
            minMatchSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, WillemiteMatchFlashSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flashIntensity, WillemiteMatchFlashSettings.minFlashIntensity)
        XCTAssertEqual(extreme.flashIntensity.sign, .plus)
        XCTAssertEqual(extreme.opacity, WillemiteMatchFlashSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchSize, WillemiteMatchFlashSettings.maxAllowedMatchSize)

        let nanValues = WillemiteMatchFlashSettings(
            durationSeconds: .nan,
            flashIntensity: .nan,
            opacity: .nan,
            minMatchSize: -1
        )
        XCTAssertEqual(nanValues.durationSeconds, WillemiteMatchFlashSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flashIntensity, WillemiteMatchFlashSettings.defaultFlashIntensity)
        XCTAssertEqual(nanValues.opacity, WillemiteMatchFlashSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchSize, WillemiteMatchFlashSettings.minAllowedMatchSize)
    }

    func testResolvedFlashWhenDisabledOffOrBelowThreshold() {
        let disabled = WillemiteMatchFlashSettings(isEnabled: false, style: .flash)
        XCTAssertFalse(disabled.resolvedFlash(matchSize: 4, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = WillemiteMatchFlashSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlash(matchSize: 4, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = WillemiteMatchFlashSettings(isEnabled: true, style: .soft, minMatchSize: 5)
        let belowPlan = settings.resolvedFlash(matchSize: 3, intensityScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.flashIntensity.sign, .plus)
    }

    func testResolvedFlashAdaptsToReduceMotion() {
        let settings = WillemiteMatchFlashSettings(
            isEnabled: true,
            style: .bloom,
            durationSeconds: 0.6,
            flashIntensity: 0.85,
            opacity: 0.9,
            minMatchSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlash(matchSize: 4, intensityScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flashIntensity, 0.5, accuracy: 0.001)
    }

    func testResolvedFlashHandlesNonFiniteAndNegativeZeroScale() {
        let settings = WillemiteMatchFlashSettings(
            isEnabled: true,
            style: .flash,
            durationSeconds: 0.28,
            flashIntensity: 0.4,
            opacity: 0.82,
            minMatchSize: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlash(matchSize: 3, intensityScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.flashIntensity, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlash(matchSize: 3, intensityScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.flashIntensity, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedFlash(matchSize: 3, intensityScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.flashIntensity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlash(matchSize: 3, intensityScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.flashIntensity, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("bad".utf8), forKey: WillemiteMatchFlashPreferences.storageKey)
        XCTAssertEqual(preferences.load(), WillemiteMatchFlashSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flash","durationSeconds":25,"flashIntensity":-2,"opacity":3,"minMatchSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: WillemiteMatchFlashPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flash)
        XCTAssertEqual(loaded.durationSeconds, WillemiteMatchFlashSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flashIntensity, WillemiteMatchFlashSettings.minFlashIntensity)
        XCTAssertEqual(loaded.opacity, WillemiteMatchFlashSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchSize, WillemiteMatchFlashSettings.minAllowedMatchSize)
    }
}
