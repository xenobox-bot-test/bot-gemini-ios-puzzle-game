import XCTest
@testable import PuzzleGameCore

final class LabradoriteTileSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LabradoriteTileSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LabradoriteTileSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LabradoriteTileSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LabradoriteTileSheenSettings())

        let custom = LabradoriteTileSheenSettings(
            isEnabled: true,
            style: .chrome,
            durationSeconds: 0.9,
            angleDegrees: 60.0,
            opacity: 0.88,
            minMatchCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LabradoriteTileSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LabradoriteTileSheenSettings(
            durationSeconds: .infinity,
            angleDegrees: -0.0,
            opacity: -.infinity,
            minMatchCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, LabradoriteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.angleDegrees, LabradoriteTileSheenSettings.minAngleDegrees)
        XCTAssertEqual(extreme.angleDegrees.sign, .plus)
        XCTAssertEqual(extreme.opacity, LabradoriteTileSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchCount, LabradoriteTileSheenSettings.maxAllowedMatchCount)

        let nanValues = LabradoriteTileSheenSettings(
            durationSeconds: .nan,
            angleDegrees: .nan,
            opacity: .nan,
            minMatchCount: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, LabradoriteTileSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.angleDegrees, LabradoriteTileSheenSettings.defaultAngleDegrees)
        XCTAssertEqual(nanValues.opacity, LabradoriteTileSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchCount, LabradoriteTileSheenSettings.minAllowedMatchCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = LabradoriteTileSheenSettings(isEnabled: false, style: .iris)
        XCTAssertFalse(disabled.resolvedSheen(matchCount: 5, angleScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LabradoriteTileSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(matchCount: 5, angleScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LabradoriteTileSheenSettings(isEnabled: true, style: .satin, minMatchCount: 6)
        let belowPlan = settings.resolvedSheen(matchCount: 3, angleScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = LabradoriteTileSheenSettings(
            isEnabled: true,
            style: .chrome,
            durationSeconds: 0.72,
            angleDegrees: 45.0,
            opacity: 0.85,
            minMatchCount: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(matchCount: 4, angleScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .satin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.angleDegrees, 0.0)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LabradoriteTileSheenSettings(
            isEnabled: true,
            style: .iris,
            durationSeconds: 0.48,
            angleDegrees: 30.0,
            opacity: 0.76,
            minMatchCount: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(matchCount: 4, angleScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.angleDegrees, 60.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(matchCount: 4, angleScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.angleDegrees, 30.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(matchCount: 4, angleScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.angleDegrees, 30.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(matchCount: 4, angleScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.angleDegrees, 15.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: LabradoriteTileSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), LabradoriteTileSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"iris","durationSeconds":99,"angleDegrees":-10,"opacity":4,"minMatchCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LabradoriteTileSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .iris)
        XCTAssertEqual(loaded.durationSeconds, LabradoriteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.angleDegrees, LabradoriteTileSheenSettings.minAngleDegrees)
        XCTAssertEqual(loaded.opacity, LabradoriteTileSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchCount, LabradoriteTileSheenSettings.minAllowedMatchCount)
    }
}
