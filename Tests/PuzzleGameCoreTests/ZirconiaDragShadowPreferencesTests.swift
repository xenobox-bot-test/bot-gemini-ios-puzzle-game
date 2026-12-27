import XCTest
@testable import PuzzleGameCore

final class ZirconiaDragShadowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZirconiaDragShadowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZirconiaDragShadowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZirconiaDragShadowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZirconiaDragShadowSettings())

        let custom = ZirconiaDragShadowSettings(
            isEnabled: true,
            style: .ambient,
            blurRadiusPoints: 18.0,
            offsetYPoints: 10.0,
            opacity: 0.45,
            respectsReduceMotion: false,
            tracksLiftProgress: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZirconiaDragShadowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZirconiaDragShadowSettings(
            blurRadiusPoints: .infinity,
            offsetYPoints: -.infinity,
            opacity: -0.0
        )
        XCTAssertEqual(extreme.blurRadiusPoints, ZirconiaDragShadowSettings.maxBlurRadiusPoints)
        XCTAssertEqual(extreme.offsetYPoints, ZirconiaDragShadowSettings.minOffsetYPoints)
        XCTAssertEqual(extreme.offsetYPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZirconiaDragShadowSettings.minOpacity)

        let nanValues = ZirconiaDragShadowSettings(
            blurRadiusPoints: .nan,
            offsetYPoints: .nan,
            opacity: .nan
        )
        XCTAssertEqual(nanValues.blurRadiusPoints, ZirconiaDragShadowSettings.defaultBlurRadiusPoints)
        XCTAssertEqual(nanValues.offsetYPoints, ZirconiaDragShadowSettings.defaultOffsetYPoints)
        XCTAssertEqual(nanValues.opacity, ZirconiaDragShadowSettings.defaultOpacity)
    }

    func testResolvedShadowWhenDisabledOffOrZeroProgress() {
        let disabled = ZirconiaDragShadowSettings(isEnabled: false, style: .soft)
        XCTAssertFalse(disabled.resolvedShadow(liftProgress: 0.8, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZirconiaDragShadowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedShadow(liftProgress: 0.8, isReduceMotionEnabled: false).isVisible)

        let zeroPlan = ZirconiaDragShadowSettings().resolvedShadow(liftProgress: -0.0, isReduceMotionEnabled: false)
        XCTAssertFalse(zeroPlan.isVisible)
        XCTAssertEqual(zeroPlan.blurRadiusPoints.sign, .plus)
    }

    func testResolvedShadowAdaptsToReduceMotion() {
        let settings = ZirconiaDragShadowSettings(
            isEnabled: true,
            style: .ambient,
            blurRadiusPoints: 20.0,
            offsetYPoints: 12.0,
            opacity: 0.5,
            respectsReduceMotion: true,
            tracksLiftProgress: true
        )
        let plan = settings.resolvedShadow(liftProgress: 0.9, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .crisp)
        XCTAssertEqual(plan.blurRadiusPoints, 6.0)
        XCTAssertEqual(plan.offsetYPoints, 3.0)
        XCTAssertEqual(plan.opacity, 0.22)
    }

    func testResolvedShadowHandlesNonFiniteProgress() {
        let settings = ZirconiaDragShadowSettings(
            isEnabled: true,
            style: .soft,
            blurRadiusPoints: 16.0,
            offsetYPoints: 8.0,
            opacity: 0.5,
            respectsReduceMotion: false,
            tracksLiftProgress: true
        )
        let infPlan = settings.resolvedShadow(liftProgress: .infinity, isReduceMotionEnabled: false)
        XCTAssertTrue(infPlan.isVisible)
        XCTAssertEqual(infPlan.blurRadiusPoints, 16.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.offsetYPoints, 8.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.opacity, 0.5, accuracy: 0.001)

        let negInfPlan = settings.resolvedShadow(liftProgress: -.infinity, isReduceMotionEnabled: false)
        XCTAssertFalse(negInfPlan.isVisible)

        let nanPlan = settings.resolvedShadow(liftProgress: .nan, isReduceMotionEnabled: false)
        XCTAssertFalse(nanPlan.isVisible)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ZirconiaDragShadowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZirconiaDragShadowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ambient","blurRadiusPoints":999,"offsetYPoints":-5,"opacity":5,"respectsReduceMotion":true,"tracksLiftProgress":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZirconiaDragShadowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ambient)
        XCTAssertEqual(loaded.blurRadiusPoints, ZirconiaDragShadowSettings.maxBlurRadiusPoints)
        XCTAssertEqual(loaded.offsetYPoints, ZirconiaDragShadowSettings.minOffsetYPoints)
        XCTAssertEqual(loaded.opacity, ZirconiaDragShadowSettings.maxOpacity)
    }
}
