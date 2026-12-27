import XCTest
@testable import PuzzleGameCore

final class IoliteTileRipplePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: IoliteTileRipplePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "IoliteTileRipplePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = IoliteTileRipplePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), IoliteTileRippleSettings())

        let custom = IoliteTileRippleSettings(
            isEnabled: true,
            style: .doubleWave,
            durationSeconds: 0.9,
            spreadPoints: 52.0,
            opacity: 0.8,
            maxRippleRings: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), IoliteTileRippleSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = IoliteTileRippleSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            maxRippleRings: 50
        )
        XCTAssertEqual(extreme.durationSeconds, IoliteTileRippleSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, IoliteTileRippleSettings.minSpreadPoints)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, IoliteTileRippleSettings.minOpacity)
        XCTAssertEqual(extreme.maxRippleRings, IoliteTileRippleSettings.maxAllowedRippleRings)

        let nanValues = IoliteTileRippleSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            maxRippleRings: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, IoliteTileRippleSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, IoliteTileRippleSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, IoliteTileRippleSettings.defaultOpacity)
        XCTAssertEqual(nanValues.maxRippleRings, IoliteTileRippleSettings.minAllowedRippleRings)
    }

    func testResolvedRippleWhenDisabledOrOff() {
        let disabled = IoliteTileRippleSettings(isEnabled: false, style: .wave)
        let disabledPlan = disabled.resolvedRipple(impactStrength: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(disabledPlan.isVisible)
        XCTAssertEqual(disabledPlan.ringCount, 0)
        XCTAssertEqual(disabledPlan.durationSeconds.sign, .plus)

        let offStyle = IoliteTileRippleSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRipple(impactStrength: 1.0, isReduceMotionEnabled: false).isVisible)
    }

    func testResolvedRippleAdaptsToReduceMotion() {
        let settings = IoliteTileRippleSettings(
            isEnabled: true,
            style: .doubleWave,
            durationSeconds: 0.7,
            spreadPoints: 40.0,
            opacity: 0.75,
            maxRippleRings: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRipple(impactStrength: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ring)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 40.0, accuracy: 0.001)
        XCTAssertEqual(plan.ringCount, 1)
    }

    func testResolvedRippleHandlesNonFiniteAndNegativeZeroStrength() {
        let settings = IoliteTileRippleSettings(
            isEnabled: true,
            style: .wave,
            durationSeconds: 0.6,
            spreadPoints: 32.0,
            opacity: 0.65,
            maxRippleRings: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRipple(impactStrength: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadPoints, 64.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRipple(impactStrength: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadPoints, 32.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRipple(impactStrength: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadPoints, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: IoliteTileRipplePreferences.storageKey)
        XCTAssertEqual(preferences.load(), IoliteTileRippleSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wave","durationSeconds":99,"spreadPoints":-10,"opacity":5,"maxRippleRings":-4,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: IoliteTileRipplePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wave)
        XCTAssertEqual(loaded.durationSeconds, IoliteTileRippleSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, IoliteTileRippleSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, IoliteTileRippleSettings.maxOpacity)
        XCTAssertEqual(loaded.maxRippleRings, IoliteTileRippleSettings.minAllowedRippleRings)
    }
}
