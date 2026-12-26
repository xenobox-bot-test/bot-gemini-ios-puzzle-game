import XCTest
@testable import PuzzleGameCore

final class GridLineOpacityPresetIntegrationTests: XCTestCase {
    #if canImport(Combine) && canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testGridLineOpacityPresetHappyPathRootViewCallbacksAndResetAll() {
        let assembly = PuzzleGameAppAssembly(
            gridLineOpacityPresetStore: InMemoryGridLineOpacityPresetStore(),
            generator: SeededGenerator(seed: 10097)
        )
        XCTAssertEqual(assembly.gridLineOpacityPresetSnapshot, GridLineOpacityPresetSnapshot())

        XCTAssertTrue(assembly.selectGridLineOpacityLevel(.subtle))
        XCTAssertEqual(assembly.gridLineOpacityPresetSnapshot?.level, .subtle)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertNotNil(rootView.gridLineOpacityPresetSnapshot)
        XCTAssertNil(rootView.gridLineOpacityPresetError)
        _ = rootView.body

        rootView.onSelectGridLineOpacityLevel?(.prominent)
        XCTAssertEqual(assembly.gridLineOpacityPresetSnapshot?.level, .prominent)

        rootView.onToggleGridLineCornerGuideDots?()
        XCTAssertTrue(assembly.gridLineOpacityPresetSnapshot?.showCornerGuideDots ?? false)

        rootView.onToggleGridLineThickerOuterBorder?()
        XCTAssertTrue(assembly.gridLineOpacityPresetSnapshot?.thickerOuterBorder ?? false)

        assembly.resetAllPlayerProgress()
        XCTAssertEqual(assembly.gridLineOpacityPresetSnapshot, GridLineOpacityPresetSnapshot())
        XCTAssertNil(assembly.lastGridLineOpacityPresetError)
    }

    @available(macOS 11.0, iOS 14.0, *)
    func testCorruptedFileBackedStorePreservesErrorAndRecoversOnReset() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("GridLineOpacityPresetIntegrationTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let suiteName = "GridLineOpacityPresetIntegrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let corruptedBytes = Data("corrupt-grid-line-opacity-preset".utf8)
        defaults.set(corruptedBytes, forKey: "puzzle_game.grid_line_opacity_preset.v1")

        let assembly = PuzzleGameAppAssembly.makeFileBacked(
            directoryURL: tempDir,
            generator: SeededGenerator(seed: 10098),
            userDefaults: defaults
        )
        XCTAssertEqual(assembly.lastGridLineOpacityPresetError, .corruptedData)

        XCTAssertFalse(assembly.selectGridLineOpacityLevel(.hidden))
        XCTAssertFalse(assembly.setGridLineCornerGuideDots(true))
        XCTAssertFalse(assembly.setGridLineThickerOuterBorder(true))
        XCTAssertEqual(defaults.data(forKey: "puzzle_game.grid_line_opacity_preset.v1"), corruptedBytes)

        let rootView = assembly.makeScreen().makeRootView()
        XCTAssertEqual(rootView.activeStoreErrorCount, 1)
        XCTAssertEqual(rootView.gridLineOpacityPresetError, .corruptedData)
        _ = rootView.body

        rootView.onResetGridLineOpacityPreset?()
        XCTAssertNil(assembly.lastGridLineOpacityPresetError)
        XCTAssertEqual(assembly.gridLineOpacityPresetSnapshot, GridLineOpacityPresetSnapshot())
    }
    #endif
}
