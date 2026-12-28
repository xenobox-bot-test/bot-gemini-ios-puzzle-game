import XCTest
@testable import PuzzleGameCore

final class BoraxTileFloatPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BoraxTileFloatPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BoraxTileFloatPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BoraxTileFloatPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BoraxTileFloatSettings())

        let custom = BoraxTileFloatSettings(
            isEnabled: true,
            style: .lift,
            durationSeconds: 0.92,
            offsetPoints: 10.0,
            opacity: 0.95,
            minTileValue: 16,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BoraxTileFloatSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BoraxTileFloatSettings(
            durationSeconds: .infinity,
            offsetPoints: -0.0,
            opacity: -.infinity,
            minTileValue: 9999
        )
        XCTAssertEqual(extreme.durationSeconds, BoraxTileFloatSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.offsetPoints, BoraxTileFloatSettings.minOffsetPoints)
        XCTAssertEqual(extreme.offsetPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, BoraxTileFloatSettings.minOpacity)
        XCTAssertEqual(extreme.minTileValue, BoraxTileFloatSettings.maxAllowedTileValue)

        let nanValues = BoraxTileFloatSettings(
            durationSeconds: .nan,
            offsetPoints: .nan,
            opacity: .nan,
            minTileValue: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, BoraxTileFloatSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.offsetPoints, BoraxTileFloatSettings.defaultOffsetPoints)
        XCTAssertEqual(nanValues.opacity, BoraxTileFloatSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileValue, BoraxTileFloatSettings.minAllowedTileValue)
    }

    func testResolvedFloatWhenDisabledOffOrBelowThreshold() {
        let disabled = BoraxTileFloatSettings(isEnabled: false, style: .bob)
        XCTAssertFalse(disabled.resolvedFloat(tileValue: 64, offsetScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BoraxTileFloatSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFloat(tileValue: 64, offsetScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BoraxTileFloatSettings(isEnabled: true, style: .hover, minTileValue: 32)
        let belowPlan = settings.resolvedFloat(tileValue: 8, offsetScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFloatAdaptsToReduceMotion() {
        let settings = BoraxTileFloatSettings(
            isEnabled: true,
            style: .lift,
            durationSeconds: 0.85,
            offsetPoints: 10.0,
            opacity: 0.9,
            minTileValue: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFloat(tileValue: 16, offsetScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .hover)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.offsetPoints, 0.0)
    }

    func testResolvedFloatHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BoraxTileFloatSettings(
            isEnabled: true,
            style: .bob,
            durationSeconds: 0.56,
            offsetPoints: 6.0,
            opacity: 0.9,
            minTileValue: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFloat(tileValue: 8, offsetScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.offsetPoints, 12.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFloat(tileValue: 8, offsetScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.offsetPoints, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFloat(tileValue: 8, offsetScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.offsetPoints, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: BoraxTileFloatPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BoraxTileFloatSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bob","durationSeconds":99,"offsetPoints":-5,"opacity":4,"minTileValue":1,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BoraxTileFloatPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bob)
        XCTAssertEqual(loaded.durationSeconds, BoraxTileFloatSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.offsetPoints, BoraxTileFloatSettings.minOffsetPoints)
        XCTAssertEqual(loaded.opacity, BoraxTileFloatSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileValue, BoraxTileFloatSettings.minAllowedTileValue)
    }
}
