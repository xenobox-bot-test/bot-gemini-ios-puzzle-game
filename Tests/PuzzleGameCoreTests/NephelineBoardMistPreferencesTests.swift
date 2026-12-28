import XCTest
@testable import PuzzleGameCore

final class NephelineBoardMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: NephelineBoardMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "NephelineBoardMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = NephelineBoardMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), NephelineBoardMistSettings())

        let custom = NephelineBoardMistSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.5,
            density: 0.7,
            opacity: 0.85,
            minIdleSeconds: 12,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), NephelineBoardMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = NephelineBoardMistSettings(
            durationSeconds: .infinity,
            density: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 300
        )
        XCTAssertEqual(extreme.durationSeconds, NephelineBoardMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.density, NephelineBoardMistSettings.minDensity)
        XCTAssertEqual(extreme.density.sign, .plus)
        XCTAssertEqual(extreme.opacity, NephelineBoardMistSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, NephelineBoardMistSettings.maxAllowedIdleSeconds)

        let nanValues = NephelineBoardMistSettings(
            durationSeconds: .nan,
            density: .nan,
            opacity: .nan,
            minIdleSeconds: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, NephelineBoardMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.density, NephelineBoardMistSettings.defaultDensity)
        XCTAssertEqual(nanValues.opacity, NephelineBoardMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, NephelineBoardMistSettings.minAllowedIdleSeconds)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = NephelineBoardMistSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedMist(idleSeconds: 10, densityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = NephelineBoardMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(idleSeconds: 10, densityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = NephelineBoardMistSettings(isEnabled: true, style: .haze, minIdleSeconds: 15)
        let belowPlan = settings.resolvedMist(idleSeconds: 4, densityScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = NephelineBoardMistSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.2,
            density: 0.75,
            opacity: 0.8,
            minIdleSeconds: 5,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(idleSeconds: 8, densityScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .haze)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.density, 0.0)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = NephelineBoardMistSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.8,
            density: 0.4,
            opacity: 0.68,
            minIdleSeconds: 5,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(idleSeconds: 6, densityScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.density, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(idleSeconds: 6, densityScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.density, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(idleSeconds: 6, densityScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.density, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(idleSeconds: 6, densityScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.density, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: NephelineBoardMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), NephelineBoardMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":99,"density":-1,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: NephelineBoardMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, NephelineBoardMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.density, NephelineBoardMistSettings.minDensity)
        XCTAssertEqual(loaded.opacity, NephelineBoardMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, NephelineBoardMistSettings.minAllowedIdleSeconds)
    }
}
