import XCTest
@testable import PuzzleGameCore

final class FluoriteGridAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: FluoriteGridAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "FluoriteGridAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = FluoriteGridAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), FluoriteGridAuraSettings())

        let custom = FluoriteGridAuraSettings(
            isEnabled: true,
            style: .bloom,
            durationSeconds: 0.85,
            spreadRatio: 0.6,
            opacity: 0.88,
            minFilledCells: 6,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), FluoriteGridAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = FluoriteGridAuraSettings(
            durationSeconds: .infinity,
            spreadRatio: -0.0,
            opacity: -.infinity,
            minFilledCells: 99
        )
        XCTAssertEqual(extreme.durationSeconds, FluoriteGridAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadRatio, FluoriteGridAuraSettings.minSpreadRatio)
        XCTAssertEqual(extreme.spreadRatio.sign, .plus)
        XCTAssertEqual(extreme.opacity, FluoriteGridAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minFilledCells, FluoriteGridAuraSettings.maxAllowedFilledCells)

        let nanValues = FluoriteGridAuraSettings(
            durationSeconds: .nan,
            spreadRatio: .nan,
            opacity: .nan,
            minFilledCells: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, FluoriteGridAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadRatio, FluoriteGridAuraSettings.defaultSpreadRatio)
        XCTAssertEqual(nanValues.opacity, FluoriteGridAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minFilledCells, FluoriteGridAuraSettings.minAllowedFilledCells)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = FluoriteGridAuraSettings(isEnabled: false, style: .prism)
        XCTAssertFalse(disabled.resolvedAura(filledCells: 6, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = FluoriteGridAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(filledCells: 6, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = FluoriteGridAuraSettings(isEnabled: true, style: .mist, minFilledCells: 8)
        let belowPlan = settings.resolvedAura(filledCells: 4, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = FluoriteGridAuraSettings(
            isEnabled: true,
            style: .bloom,
            durationSeconds: 0.7,
            spreadRatio: 0.65,
            opacity: 0.82,
            minFilledCells: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(filledCells: 5, spreadScale: 1.4, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mist)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadRatio, 0.0)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = FluoriteGridAuraSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.52,
            spreadRatio: 0.4,
            opacity: 0.7,
            minFilledCells: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(filledCells: 5, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadRatio, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(filledCells: 5, spreadScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.spreadRatio, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(filledCells: 5, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadRatio, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(filledCells: 5, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadRatio, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: FluoriteGridAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), FluoriteGridAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"prism","durationSeconds":99,"spreadRatio":-1,"opacity":4,"minFilledCells":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: FluoriteGridAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .prism)
        XCTAssertEqual(loaded.durationSeconds, FluoriteGridAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadRatio, FluoriteGridAuraSettings.minSpreadRatio)
        XCTAssertEqual(loaded.opacity, FluoriteGridAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minFilledCells, FluoriteGridAuraSettings.minAllowedFilledCells)
    }
}
