import XCTest
@testable import PuzzleGameCore

final class AmetrineTilePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AmetrineTilePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AmetrineTilePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AmetrineTilePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AmetrineTilePulseSettings())

        let custom = AmetrineTilePulseSettings(
            isEnabled: true,
            style: .dual,
            durationSeconds: 0.85,
            scalePeak: 1.25,
            opacity: 0.9,
            minTileValue: 16,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AmetrineTilePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AmetrineTilePulseSettings(
            durationSeconds: .infinity,
            scalePeak: -0.0,
            opacity: -.infinity,
            minTileValue: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, AmetrineTilePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.scalePeak, AmetrineTilePulseSettings.minScalePeak)
        XCTAssertEqual(extreme.scalePeak.sign, .plus)
        XCTAssertEqual(extreme.opacity, AmetrineTilePulseSettings.minOpacity)
        XCTAssertEqual(extreme.minTileValue, AmetrineTilePulseSettings.maxAllowedTileValue)

        let nanValues = AmetrineTilePulseSettings(
            durationSeconds: .nan,
            scalePeak: .nan,
            opacity: .nan,
            minTileValue: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, AmetrineTilePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.scalePeak, AmetrineTilePulseSettings.defaultScalePeak)
        XCTAssertEqual(nanValues.opacity, AmetrineTilePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileValue, AmetrineTilePulseSettings.minAllowedTileValue)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = AmetrineTilePulseSettings(isEnabled: false, style: .chime)
        XCTAssertFalse(disabled.resolvedPulse(tileValue: 64, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AmetrineTilePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(tileValue: 64, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AmetrineTilePulseSettings(isEnabled: true, style: .breath, minTileValue: 32)
        let belowPlan = settings.resolvedPulse(tileValue: 8, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = AmetrineTilePulseSettings(
            isEnabled: true,
            style: .dual,
            durationSeconds: 0.72,
            scalePeak: 1.2,
            opacity: 0.82,
            minTileValue: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(tileValue: 16, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .breath)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.scalePeak, 1.0, accuracy: 0.001)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AmetrineTilePulseSettings(
            isEnabled: true,
            style: .chime,
            durationSeconds: 0.46,
            scalePeak: 1.2,
            opacity: 0.78,
            minTileValue: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(tileValue: 8, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.scalePeak, 1.3, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(tileValue: 8, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.scalePeak, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(tileValue: 8, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.scalePeak, 1.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: AmetrineTilePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), AmetrineTilePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"chime","durationSeconds":99,"scalePeak":0.2,"opacity":4,"minTileValue":1,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AmetrineTilePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .chime)
        XCTAssertEqual(loaded.durationSeconds, AmetrineTilePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.scalePeak, AmetrineTilePulseSettings.minScalePeak)
        XCTAssertEqual(loaded.opacity, AmetrineTilePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileValue, AmetrineTilePulseSettings.minAllowedTileValue)
    }
}
