import XCTest
@testable import PuzzleGameCore

final class LawsoniteTileTiltPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LawsoniteTileTiltPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LawsoniteTileTiltPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LawsoniteTileTiltPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LawsoniteTileTiltSettings())

        let custom = LawsoniteTileTiltSettings(
            isEnabled: true,
            style: .dynamic,
            durationSeconds: 0.42,
            maxAngleDegrees: 10.0,
            opacity: 0.94,
            minTileTier: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LawsoniteTileTiltSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LawsoniteTileTiltSettings(
            durationSeconds: .infinity,
            maxAngleDegrees: -0.0,
            opacity: -.infinity,
            minTileTier: 99
        )
        XCTAssertEqual(extreme.durationSeconds, LawsoniteTileTiltSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.maxAngleDegrees, LawsoniteTileTiltSettings.minMaxAngleDegrees)
        XCTAssertEqual(extreme.maxAngleDegrees.sign, .plus)
        XCTAssertEqual(extreme.opacity, LawsoniteTileTiltSettings.minOpacity)
        XCTAssertEqual(extreme.minTileTier, LawsoniteTileTiltSettings.maxAllowedTileTier)

        let nanValues = LawsoniteTileTiltSettings(
            durationSeconds: .nan,
            maxAngleDegrees: .nan,
            opacity: .nan,
            minTileTier: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, LawsoniteTileTiltSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.maxAngleDegrees, LawsoniteTileTiltSettings.defaultMaxAngleDegrees)
        XCTAssertEqual(nanValues.opacity, LawsoniteTileTiltSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileTier, LawsoniteTileTiltSettings.minAllowedTileTier)
    }

    func testResolvedTiltWhenDisabledOffOrBelowThreshold() {
        let disabled = LawsoniteTileTiltSettings(isEnabled: false, style: .angled)
        XCTAssertFalse(disabled.resolvedTilt(tileTier: 4, angleScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LawsoniteTileTiltSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTilt(tileTier: 4, angleScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LawsoniteTileTiltSettings(isEnabled: true, style: .subtle, minTileTier: 5)
        let belowPlan = settings.resolvedTilt(tileTier: 2, angleScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedTiltAdaptsToReduceMotion() {
        let settings = LawsoniteTileTiltSettings(
            isEnabled: true,
            style: .dynamic,
            durationSeconds: 0.4,
            maxAngleDegrees: 8.0,
            opacity: 0.9,
            minTileTier: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTilt(tileTier: 4, angleScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.maxAngleDegrees, 0.0)
    }

    func testResolvedTiltHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LawsoniteTileTiltSettings(
            isEnabled: true,
            style: .angled,
            durationSeconds: 0.26,
            maxAngleDegrees: 8.0,
            opacity: 0.9,
            minTileTier: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTilt(tileTier: 4, angleScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.maxAngleDegrees, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTilt(tileTier: 4, angleScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.maxAngleDegrees, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTilt(tileTier: 4, angleScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.maxAngleDegrees, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTilt(tileTier: 4, angleScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.maxAngleDegrees, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: LawsoniteTileTiltPreferences.storageKey)
        XCTAssertEqual(preferences.load(), LawsoniteTileTiltSettings())

        let outOfRange = #"{"isEnabled":true,"style":"angled","durationSeconds":99,"maxAngleDegrees":-10,"opacity":4,"minTileTier":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LawsoniteTileTiltPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .angled)
        XCTAssertEqual(loaded.durationSeconds, LawsoniteTileTiltSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.maxAngleDegrees, LawsoniteTileTiltSettings.minMaxAngleDegrees)
        XCTAssertEqual(loaded.opacity, LawsoniteTileTiltSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileTier, LawsoniteTileTiltSettings.minAllowedTileTier)
    }
}
