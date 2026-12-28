import XCTest
@testable import PuzzleGameCore

final class UvaroviteBoardGlazePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: UvaroviteBoardGlazePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "UvaroviteBoardGlazePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = UvaroviteBoardGlazePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), UvaroviteBoardGlazeSettings())

        let custom = UvaroviteBoardGlazeSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 0.9,
            sheenStrength: 0.78,
            opacity: 0.88,
            minBoardLevel: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), UvaroviteBoardGlazeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = UvaroviteBoardGlazeSettings(
            durationSeconds: .infinity,
            sheenStrength: -0.0,
            opacity: -.infinity,
            minBoardLevel: 200
        )
        XCTAssertEqual(extreme.durationSeconds, UvaroviteBoardGlazeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenStrength, UvaroviteBoardGlazeSettings.minSheenStrength)
        XCTAssertEqual(extreme.sheenStrength.sign, .plus)
        XCTAssertEqual(extreme.opacity, UvaroviteBoardGlazeSettings.minOpacity)
        XCTAssertEqual(extreme.minBoardLevel, UvaroviteBoardGlazeSettings.maxAllowedBoardLevel)

        let nanValues = UvaroviteBoardGlazeSettings(
            durationSeconds: .nan,
            sheenStrength: .nan,
            opacity: .nan,
            minBoardLevel: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, UvaroviteBoardGlazeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenStrength, UvaroviteBoardGlazeSettings.defaultSheenStrength)
        XCTAssertEqual(nanValues.opacity, UvaroviteBoardGlazeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minBoardLevel, UvaroviteBoardGlazeSettings.minAllowedBoardLevel)
    }

    func testResolvedGlazeWhenDisabledOffOrBelowThreshold() {
        let disabled = UvaroviteBoardGlazeSettings(isEnabled: false, style: .crystal)
        XCTAssertFalse(disabled.resolvedGlaze(boardLevel: 5, sheenScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = UvaroviteBoardGlazeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlaze(boardLevel: 5, sheenScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = UvaroviteBoardGlazeSettings(isEnabled: true, style: .moss, minBoardLevel: 10)
        let belowPlan = settings.resolvedGlaze(boardLevel: 3, sheenScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlazeAdaptsToReduceMotion() {
        let settings = UvaroviteBoardGlazeSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 0.75,
            sheenStrength: 0.8,
            opacity: 0.85,
            minBoardLevel: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlaze(boardLevel: 4, sheenScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .moss)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenStrength, 0.0)
    }

    func testResolvedGlazeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = UvaroviteBoardGlazeSettings(
            isEnabled: true,
            style: .crystal,
            durationSeconds: 0.54,
            sheenStrength: 0.4,
            opacity: 0.72,
            minBoardLevel: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlaze(boardLevel: 2, sheenScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenStrength, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlaze(boardLevel: 2, sheenScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenStrength, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedGlaze(boardLevel: 2, sheenScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenStrength, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlaze(boardLevel: 2, sheenScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenStrength, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: UvaroviteBoardGlazePreferences.storageKey)
        XCTAssertEqual(preferences.load(), UvaroviteBoardGlazeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crystal","durationSeconds":99,"sheenStrength":-1,"opacity":4,"minBoardLevel":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: UvaroviteBoardGlazePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crystal)
        XCTAssertEqual(loaded.durationSeconds, UvaroviteBoardGlazeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenStrength, UvaroviteBoardGlazeSettings.minSheenStrength)
        XCTAssertEqual(loaded.opacity, UvaroviteBoardGlazeSettings.maxOpacity)
        XCTAssertEqual(loaded.minBoardLevel, UvaroviteBoardGlazeSettings.minAllowedBoardLevel)
    }
}
