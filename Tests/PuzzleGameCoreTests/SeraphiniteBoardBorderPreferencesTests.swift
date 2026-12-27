import XCTest
@testable import PuzzleGameCore

final class SeraphiniteBoardBorderPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SeraphiniteBoardBorderPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SeraphiniteBoardBorderPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SeraphiniteBoardBorderPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SeraphiniteBoardBorderSettings())

        let custom = SeraphiniteBoardBorderSettings(
            isEnabled: true,
            style: .glowing,
            thicknessPoints: 4.0,
            cornerRadiusPoints: 18.0,
            opacity: 0.9,
            pulseCycles: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SeraphiniteBoardBorderSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SeraphiniteBoardBorderSettings(
            thicknessPoints: .infinity,
            cornerRadiusPoints: -0.0,
            opacity: -.infinity,
            pulseCycles: 99
        )
        XCTAssertEqual(extreme.thicknessPoints, SeraphiniteBoardBorderSettings.maxThicknessPoints)
        XCTAssertEqual(extreme.cornerRadiusPoints, 0.0)
        XCTAssertEqual(extreme.cornerRadiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, SeraphiniteBoardBorderSettings.minOpacity)
        XCTAssertEqual(extreme.pulseCycles, SeraphiniteBoardBorderSettings.maxAllowedPulseCycles)

        let nanValues = SeraphiniteBoardBorderSettings(
            thicknessPoints: .nan,
            cornerRadiusPoints: .nan,
            opacity: .nan,
            pulseCycles: -5
        )
        XCTAssertEqual(nanValues.thicknessPoints, SeraphiniteBoardBorderSettings.defaultThicknessPoints)
        XCTAssertEqual(nanValues.cornerRadiusPoints, SeraphiniteBoardBorderSettings.defaultCornerRadiusPoints)
        XCTAssertEqual(nanValues.opacity, SeraphiniteBoardBorderSettings.defaultOpacity)
        XCTAssertEqual(nanValues.pulseCycles, SeraphiniteBoardBorderSettings.minAllowedPulseCycles)
    }

    func testResolvedBorderWhenDisabledOrOff() {
        let disabled = SeraphiniteBoardBorderSettings(isEnabled: false, style: .framed)
        let disabledPlan = disabled.resolvedBorder(emphasisScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(disabledPlan.isVisible)
        XCTAssertEqual(disabledPlan.pulseCycles, 0)
        XCTAssertEqual(disabledPlan.thicknessPoints.sign, .plus)

        let offStyle = SeraphiniteBoardBorderSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBorder(emphasisScale: 1.0, isReduceMotionEnabled: false).isVisible)
    }

    func testResolvedBorderAdaptsToReduceMotion() {
        let settings = SeraphiniteBoardBorderSettings(
            isEnabled: true,
            style: .glowing,
            thicknessPoints: 3.0,
            cornerRadiusPoints: 16.0,
            opacity: 0.85,
            pulseCycles: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBorder(emphasisScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .hairline)
        XCTAssertEqual(plan.thicknessPoints, 3.0, accuracy: 0.001)
        XCTAssertEqual(plan.pulseCycles, 0)
    }

    func testResolvedBorderHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SeraphiniteBoardBorderSettings(
            isEnabled: true,
            style: .framed,
            thicknessPoints: 2.0,
            cornerRadiusPoints: 12.0,
            opacity: 0.78,
            pulseCycles: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBorder(emphasisScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.thicknessPoints, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBorder(emphasisScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.thicknessPoints, 2.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBorder(emphasisScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.thicknessPoints, 1.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: SeraphiniteBoardBorderPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SeraphiniteBoardBorderSettings())

        let outOfRange = #"{"isEnabled":true,"style":"framed","thicknessPoints":99,"cornerRadiusPoints":-10,"opacity":4,"pulseCycles":-3,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SeraphiniteBoardBorderPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .framed)
        XCTAssertEqual(loaded.thicknessPoints, SeraphiniteBoardBorderSettings.maxThicknessPoints)
        XCTAssertEqual(loaded.cornerRadiusPoints, SeraphiniteBoardBorderSettings.minCornerRadiusPoints)
        XCTAssertEqual(loaded.opacity, SeraphiniteBoardBorderSettings.maxOpacity)
        XCTAssertEqual(loaded.pulseCycles, SeraphiniteBoardBorderSettings.minAllowedPulseCycles)
    }
}
