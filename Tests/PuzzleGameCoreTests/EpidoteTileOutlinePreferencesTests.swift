import XCTest
@testable import PuzzleGameCore

final class EpidoteTileOutlinePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: EpidoteTileOutlinePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "EpidoteTileOutlinePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = EpidoteTileOutlinePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), EpidoteTileOutlineSettings())

        let custom = EpidoteTileOutlineSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.65,
            outlineWidth: 4.0,
            opacity: 0.92,
            minSelectionCount: 2,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), EpidoteTileOutlineSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = EpidoteTileOutlineSettings(
            durationSeconds: .infinity,
            outlineWidth: -0.0,
            opacity: -.infinity,
            minSelectionCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, EpidoteTileOutlineSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.outlineWidth, EpidoteTileOutlineSettings.minOutlineWidth)
        XCTAssertEqual(extreme.outlineWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, EpidoteTileOutlineSettings.minOpacity)
        XCTAssertEqual(extreme.minSelectionCount, EpidoteTileOutlineSettings.maxAllowedSelectionCount)

        let nanValues = EpidoteTileOutlineSettings(
            durationSeconds: .nan,
            outlineWidth: .nan,
            opacity: .nan,
            minSelectionCount: -1
        )
        XCTAssertEqual(nanValues.durationSeconds, EpidoteTileOutlineSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.outlineWidth, EpidoteTileOutlineSettings.defaultOutlineWidth)
        XCTAssertEqual(nanValues.opacity, EpidoteTileOutlineSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minSelectionCount, EpidoteTileOutlineSettings.minAllowedSelectionCount)
    }

    func testResolvedOutlineWhenDisabledOffOrBelowThreshold() {
        let disabled = EpidoteTileOutlineSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedOutline(selectionCount: 2, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = EpidoteTileOutlineSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedOutline(selectionCount: 2, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = EpidoteTileOutlineSettings(isEnabled: true, style: .crisp, minSelectionCount: 4)
        let belowPlan = settings.resolvedOutline(selectionCount: 2, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.outlineWidth.sign, .plus)
    }

    func testResolvedOutlineAdaptsToReduceMotion() {
        let settings = EpidoteTileOutlineSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.8,
            outlineWidth: 3.5,
            opacity: 0.85,
            minSelectionCount: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedOutline(selectionCount: 2, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .crisp)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.outlineWidth, 3.5, accuracy: 0.001)
    }

    func testResolvedOutlineHandlesNonFiniteAndNegativeZeroScale() {
        let settings = EpidoteTileOutlineSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.35,
            outlineWidth: 4.0,
            opacity: 0.85,
            minSelectionCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedOutline(selectionCount: 2, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.outlineWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedOutline(selectionCount: 2, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.outlineWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedOutline(selectionCount: 2, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.outlineWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedOutline(selectionCount: 2, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.outlineWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: EpidoteTileOutlinePreferences.storageKey)
        XCTAssertEqual(preferences.load(), EpidoteTileOutlineSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":35,"outlineWidth":-3,"opacity":4,"minSelectionCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: EpidoteTileOutlinePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, EpidoteTileOutlineSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.outlineWidth, EpidoteTileOutlineSettings.minOutlineWidth)
        XCTAssertEqual(loaded.opacity, EpidoteTileOutlineSettings.maxOpacity)
        XCTAssertEqual(loaded.minSelectionCount, EpidoteTileOutlineSettings.minAllowedSelectionCount)
    }
}
