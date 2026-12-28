import XCTest
@testable import PuzzleGameCore

final class ScoleciteBoardGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ScoleciteBoardGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ScoleciteBoardGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ScoleciteBoardGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ScoleciteBoardGlowSettings())

        let custom = ScoleciteBoardGlowSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 1.0,
            radiusPoints: 28.0,
            opacity: 0.84,
            minBoardSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ScoleciteBoardGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ScoleciteBoardGlowSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minBoardSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ScoleciteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, ScoleciteBoardGlowSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, ScoleciteBoardGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minBoardSize, ScoleciteBoardGlowSettings.maxAllowedBoardSize)

        let nanValues = ScoleciteBoardGlowSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minBoardSize: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ScoleciteBoardGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, ScoleciteBoardGlowSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, ScoleciteBoardGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minBoardSize, ScoleciteBoardGlowSettings.minAllowedBoardSize)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = ScoleciteBoardGlowSettings(isEnabled: false, style: .frame)
        XCTAssertFalse(disabled.resolvedGlow(boardSize: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ScoleciteBoardGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(boardSize: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ScoleciteBoardGlowSettings(isEnabled: true, style: .mist, minBoardSize: 5)
        let belowPlan = settings.resolvedGlow(boardSize: 4, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = ScoleciteBoardGlowSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.9,
            radiusPoints: 24.0,
            opacity: 0.78,
            minBoardSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(boardSize: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mist)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 24.0, accuracy: 0.001)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ScoleciteBoardGlowSettings(
            isEnabled: true,
            style: .frame,
            durationSeconds: 0.6,
            radiusPoints: 18.0,
            opacity: 0.66,
            minBoardSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(boardSize: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 36.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(boardSize: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 18.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(boardSize: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 9.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ScoleciteBoardGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ScoleciteBoardGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"frame","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minBoardSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ScoleciteBoardGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .frame)
        XCTAssertEqual(loaded.durationSeconds, ScoleciteBoardGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, ScoleciteBoardGlowSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, ScoleciteBoardGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minBoardSize, ScoleciteBoardGlowSettings.minAllowedBoardSize)
    }
}
