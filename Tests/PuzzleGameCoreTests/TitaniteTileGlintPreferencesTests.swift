import XCTest
@testable import PuzzleGameCore

final class TitaniteTileGlintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TitaniteTileGlintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TitaniteTileGlintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TitaniteTileGlintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TitaniteTileGlintSettings())

        let custom = TitaniteTileGlintSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.85,
            angleDegrees: 45.0,
            opacity: 0.9,
            minTileTier: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TitaniteTileGlintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TitaniteTileGlintSettings(
            durationSeconds: .infinity,
            angleDegrees: -0.0,
            opacity: -.infinity,
            minTileTier: 99
        )
        XCTAssertEqual(extreme.durationSeconds, TitaniteTileGlintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.angleDegrees, TitaniteTileGlintSettings.minAngleDegrees)
        XCTAssertEqual(extreme.angleDegrees.sign, .plus)
        XCTAssertEqual(extreme.opacity, TitaniteTileGlintSettings.minOpacity)
        XCTAssertEqual(extreme.minTileTier, TitaniteTileGlintSettings.maxAllowedTileTier)

        let nanValues = TitaniteTileGlintSettings(
            durationSeconds: .nan,
            angleDegrees: .nan,
            opacity: .nan,
            minTileTier: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, TitaniteTileGlintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.angleDegrees, TitaniteTileGlintSettings.defaultAngleDegrees)
        XCTAssertEqual(nanValues.opacity, TitaniteTileGlintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileTier, TitaniteTileGlintSettings.minAllowedTileTier)
    }

    func testResolvedGlintWhenDisabledOffOrBelowThreshold() {
        let disabled = TitaniteTileGlintSettings(isEnabled: false, style: .diagonal)
        XCTAssertFalse(disabled.resolvedGlint(tileTier: 4, angleScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TitaniteTileGlintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlint(tileTier: 4, angleScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TitaniteTileGlintSettings(isEnabled: true, style: .fleck, minTileTier: 5)
        let belowPlan = settings.resolvedGlint(tileTier: 2, angleScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlintAdaptsToReduceMotion() {
        let settings = TitaniteTileGlintSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.72,
            angleDegrees: 40.0,
            opacity: 0.82,
            minTileTier: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlint(tileTier: 4, angleScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .fleck)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.angleDegrees, 0.0)
    }

    func testResolvedGlintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TitaniteTileGlintSettings(
            isEnabled: true,
            style: .diagonal,
            durationSeconds: 0.48,
            angleDegrees: 30.0,
            opacity: 0.76,
            minTileTier: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlint(tileTier: 4, angleScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.angleDegrees, 60.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlint(tileTier: 4, angleScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.angleDegrees, 30.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlint(tileTier: 4, angleScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.angleDegrees, 15.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: TitaniteTileGlintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), TitaniteTileGlintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"diagonal","durationSeconds":99,"angleDegrees":-10,"opacity":4,"minTileTier":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TitaniteTileGlintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .diagonal)
        XCTAssertEqual(loaded.durationSeconds, TitaniteTileGlintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.angleDegrees, TitaniteTileGlintSettings.minAngleDegrees)
        XCTAssertEqual(loaded.opacity, TitaniteTileGlintSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileTier, TitaniteTileGlintSettings.minAllowedTileTier)
    }
}
