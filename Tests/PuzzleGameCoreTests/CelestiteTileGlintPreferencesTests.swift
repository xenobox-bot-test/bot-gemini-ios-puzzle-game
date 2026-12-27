import XCTest
@testable import PuzzleGameCore

final class CelestiteTileGlintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CelestiteTileGlintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CelestiteTileGlintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CelestiteTileGlintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CelestiteTileGlintSettings())

        let custom = CelestiteTileGlintSettings(
            isEnabled: true,
            style: .starlight,
            intervalSeconds: 6.0,
            sweepDurationMs: 500.0,
            opacity: 0.65,
            minTierLevel: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CelestiteTileGlintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CelestiteTileGlintSettings(
            intervalSeconds: .infinity,
            sweepDurationMs: -.infinity,
            opacity: -0.0,
            minTierLevel: 99
        )
        XCTAssertEqual(extreme.intervalSeconds, CelestiteTileGlintSettings.maxIntervalSeconds)
        XCTAssertEqual(extreme.sweepDurationMs, CelestiteTileGlintSettings.minSweepDurationMs)
        XCTAssertEqual(extreme.opacity, CelestiteTileGlintSettings.minOpacity)
        XCTAssertEqual(extreme.opacity.sign, .plus)
        XCTAssertEqual(extreme.minTierLevel, CelestiteTileGlintSettings.maxAllowedTierLevel)

        let nanValues = CelestiteTileGlintSettings(
            intervalSeconds: .nan,
            sweepDurationMs: .nan,
            opacity: .nan,
            minTierLevel: 0
        )
        XCTAssertEqual(nanValues.intervalSeconds, CelestiteTileGlintSettings.defaultIntervalSeconds)
        XCTAssertEqual(nanValues.sweepDurationMs, CelestiteTileGlintSettings.defaultSweepDurationMs)
        XCTAssertEqual(nanValues.opacity, CelestiteTileGlintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTierLevel, CelestiteTileGlintSettings.minAllowedTierLevel)
    }

    func testResolvedGlintWhenDisabledOffOrBelowTier() {
        let disabled = CelestiteTileGlintSettings(isEnabled: false, style: .diagonal)
        XCTAssertFalse(disabled.resolvedGlint(tierLevel: 5, ambientScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CelestiteTileGlintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlint(tierLevel: 5, ambientScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CelestiteTileGlintSettings(isEnabled: true, style: .shimmer, minTierLevel: 4)
        let belowPlan = settings.resolvedGlint(tierLevel: 3, ambientScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlintRespectsReduceMotion() {
        let settings = CelestiteTileGlintSettings(
            isEnabled: true,
            style: .starlight,
            minTierLevel: 2,
            respectsReduceMotion: true
        )
        XCTAssertFalse(settings.resolvedGlint(tierLevel: 5, ambientScale: 1.0, isReduceMotionEnabled: true).isVisible)
    }

    func testResolvedGlintHandlesNonFiniteAndNegativeZeroAmbientScale() {
        let settings = CelestiteTileGlintSettings(
            isEnabled: true,
            style: .diagonal,
            opacity: 0.4,
            minTierLevel: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlint(tierLevel: 4, ambientScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.opacity, 0.72, accuracy: 0.001)

        let nanPlan = settings.resolvedGlint(tierLevel: 4, ambientScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.opacity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlint(tierLevel: 4, ambientScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.opacity, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: CelestiteTileGlintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CelestiteTileGlintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"starlight","intervalSeconds":999,"sweepDurationMs":1,"opacity":5,"minTierLevel":99,"respectsReduceMotion":true}"#
        defaults.set(Data(outOfRange.utf8), forKey: CelestiteTileGlintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .starlight)
        XCTAssertEqual(loaded.intervalSeconds, CelestiteTileGlintSettings.maxIntervalSeconds)
        XCTAssertEqual(loaded.sweepDurationMs, CelestiteTileGlintSettings.minSweepDurationMs)
        XCTAssertEqual(loaded.opacity, CelestiteTileGlintSettings.maxOpacity)
        XCTAssertEqual(loaded.minTierLevel, CelestiteTileGlintSettings.maxAllowedTierLevel)
    }
}
