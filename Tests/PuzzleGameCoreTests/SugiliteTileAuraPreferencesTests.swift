import XCTest
@testable import PuzzleGameCore

final class SugiliteTileAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SugiliteTileAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SugiliteTileAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SugiliteTileAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SugiliteTileAuraSettings())

        let custom = SugiliteTileAuraSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.3,
            blurPoints: 28.0,
            opacity: 0.78,
            minTileTier: 6,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SugiliteTileAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SugiliteTileAuraSettings(
            durationSeconds: .infinity,
            blurPoints: -0.0,
            opacity: -.infinity,
            minTileTier: 99
        )
        XCTAssertEqual(extreme.durationSeconds, SugiliteTileAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.blurPoints, SugiliteTileAuraSettings.minBlurPoints)
        XCTAssertEqual(extreme.blurPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, SugiliteTileAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minTileTier, SugiliteTileAuraSettings.maxAllowedTileTier)

        let nanValues = SugiliteTileAuraSettings(
            durationSeconds: .nan,
            blurPoints: .nan,
            opacity: .nan,
            minTileTier: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, SugiliteTileAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.blurPoints, SugiliteTileAuraSettings.defaultBlurPoints)
        XCTAssertEqual(nanValues.opacity, SugiliteTileAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileTier, SugiliteTileAuraSettings.minAllowedTileTier)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = SugiliteTileAuraSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedAura(tileTier: 8, blurScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SugiliteTileAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(tileTier: 8, blurScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SugiliteTileAuraSettings(isEnabled: true, style: .halo, minTileTier: 5)
        let belowPlan = settings.resolvedAura(tileTier: 3, blurScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = SugiliteTileAuraSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.9,
            blurPoints: 20.0,
            opacity: 0.65,
            minTileTier: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(tileTier: 6, blurScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .halo)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.blurPoints, 20.0, accuracy: 0.001)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SugiliteTileAuraSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.7,
            blurPoints: 16.0,
            opacity: 0.58,
            minTileTier: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(tileTier: 5, blurScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.blurPoints, 32.0, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(tileTier: 5, blurScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.blurPoints, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(tileTier: 5, blurScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.blurPoints, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: SugiliteTileAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SugiliteTileAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":99,"blurPoints":-5,"opacity":4,"minTileTier":-3,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SugiliteTileAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, SugiliteTileAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.blurPoints, SugiliteTileAuraSettings.minBlurPoints)
        XCTAssertEqual(loaded.opacity, SugiliteTileAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileTier, SugiliteTileAuraSettings.minAllowedTileTier)
    }
}
