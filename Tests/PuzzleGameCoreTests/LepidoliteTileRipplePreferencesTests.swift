import XCTest
@testable import PuzzleGameCore

final class LepidoliteTileRipplePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LepidoliteTileRipplePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LepidoliteTileRipplePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LepidoliteTileRipplePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LepidoliteTileRippleSettings())

        let custom = LepidoliteTileRippleSettings(
            isEnabled: true,
            style: .echo,
            durationSeconds: 0.85,
            spreadPoints: 36.0,
            opacity: 0.86,
            minTileValue: 16,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LepidoliteTileRippleSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LepidoliteTileRippleSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            minTileValue: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, LepidoliteTileRippleSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, LepidoliteTileRippleSettings.minSpreadPoints)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, LepidoliteTileRippleSettings.minOpacity)
        XCTAssertEqual(extreme.minTileValue, LepidoliteTileRippleSettings.maxAllowedTileValue)

        let nanValues = LepidoliteTileRippleSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            minTileValue: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, LepidoliteTileRippleSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, LepidoliteTileRippleSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, LepidoliteTileRippleSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileValue, LepidoliteTileRippleSettings.minAllowedTileValue)
    }

    func testResolvedRippleWhenDisabledOffOrBelowThreshold() {
        let disabled = LepidoliteTileRippleSettings(isEnabled: false, style: .crest)
        XCTAssertFalse(disabled.resolvedRipple(tileValue: 64, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LepidoliteTileRippleSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRipple(tileValue: 64, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LepidoliteTileRippleSettings(isEnabled: true, style: .ring, minTileValue: 32)
        let belowPlan = settings.resolvedRipple(tileValue: 8, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRippleAdaptsToReduceMotion() {
        let settings = LepidoliteTileRippleSettings(
            isEnabled: true,
            style: .echo,
            durationSeconds: 0.72,
            spreadPoints: 28.0,
            opacity: 0.8,
            minTileValue: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRipple(tileValue: 16, spreadScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ring)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 28.0, accuracy: 0.001)
    }

    func testResolvedRippleHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LepidoliteTileRippleSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 0.48,
            spreadPoints: 20.0,
            opacity: 0.72,
            minTileValue: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRipple(tileValue: 8, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadPoints, 40.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRipple(tileValue: 8, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadPoints, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRipple(tileValue: 8, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadPoints, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: LepidoliteTileRipplePreferences.storageKey)
        XCTAssertEqual(preferences.load(), LepidoliteTileRippleSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crest","durationSeconds":99,"spreadPoints":-5,"opacity":4,"minTileValue":1,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LepidoliteTileRipplePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crest)
        XCTAssertEqual(loaded.durationSeconds, LepidoliteTileRippleSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, LepidoliteTileRippleSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, LepidoliteTileRippleSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileValue, LepidoliteTileRippleSettings.minAllowedTileValue)
    }
}
