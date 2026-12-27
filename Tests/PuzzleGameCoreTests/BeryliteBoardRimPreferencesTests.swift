import XCTest
@testable import PuzzleGameCore

final class BeryliteBoardRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BeryliteBoardRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BeryliteBoardRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BeryliteBoardRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BeryliteBoardRimSettings())

        let custom = BeryliteBoardRimSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.75,
            widthPoints: 5.5,
            opacity: 0.85,
            minBoardSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BeryliteBoardRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BeryliteBoardRimSettings(
            durationSeconds: .infinity,
            widthPoints: -0.0,
            opacity: -.infinity,
            minBoardSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, BeryliteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.widthPoints, BeryliteBoardRimSettings.minWidthPoints)
        XCTAssertEqual(extreme.widthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, BeryliteBoardRimSettings.minOpacity)
        XCTAssertEqual(extreme.minBoardSize, BeryliteBoardRimSettings.maxAllowedBoardSize)

        let nanValues = BeryliteBoardRimSettings(
            durationSeconds: .nan,
            widthPoints: .nan,
            opacity: .nan,
            minBoardSize: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BeryliteBoardRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.widthPoints, BeryliteBoardRimSettings.defaultWidthPoints)
        XCTAssertEqual(nanValues.opacity, BeryliteBoardRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minBoardSize, BeryliteBoardRimSettings.minAllowedBoardSize)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = BeryliteBoardRimSettings(isEnabled: false, style: .bevel)
        XCTAssertFalse(disabled.resolvedRim(boardSize: 4, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BeryliteBoardRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(boardSize: 4, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BeryliteBoardRimSettings(isEnabled: true, style: .hairline, minBoardSize: 5)
        let belowPlan = settings.resolvedRim(boardSize: 4, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = BeryliteBoardRimSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.65,
            widthPoints: 4.0,
            opacity: 0.78,
            minBoardSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(boardSize: 4, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .hairline)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.widthPoints, 4.0, accuracy: 0.001)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BeryliteBoardRimSettings(
            isEnabled: true,
            style: .bevel,
            durationSeconds: 0.42,
            widthPoints: 3.0,
            opacity: 0.7,
            minBoardSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(boardSize: 4, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.widthPoints, 6.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(boardSize: 4, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.widthPoints, 3.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(boardSize: 4, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.widthPoints, 1.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: BeryliteBoardRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BeryliteBoardRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bevel","durationSeconds":99,"widthPoints":-5,"opacity":4,"minBoardSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BeryliteBoardRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bevel)
        XCTAssertEqual(loaded.durationSeconds, BeryliteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.widthPoints, BeryliteBoardRimSettings.minWidthPoints)
        XCTAssertEqual(loaded.opacity, BeryliteBoardRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minBoardSize, BeryliteBoardRimSettings.minAllowedBoardSize)
    }
}
