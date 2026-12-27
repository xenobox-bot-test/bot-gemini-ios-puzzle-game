import Foundation
import XCTest
@testable import PuzzleGameCore

final class BoardThemeContrastAuditTests: XCTestCase {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "puzzle.board.theme.contrast.audit.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }

    func testColorLuminanceAndPresetAudit() {
        let black = BoardContrastColor(hex: "#000000")!
        let white = BoardContrastColor(hex: "FFFFFF")!
        XCTAssertEqual(black.contrastRatio(against: white), 21.0, accuracy: 0.01)
        XCTAssertEqual(BoardContrastRating(ratio: 21.0), .aaa)
        XCTAssertEqual(BoardContrastRating(ratio: 4.5), .aaNormal)
        XCTAssertEqual(BoardContrastRating(ratio: 3.2), .aaLarge)
        XCTAssertEqual(BoardContrastRating(ratio: 2.1), .fail)
        XCTAssertNil(BoardContrastColor(hex: "invalid"))

        let snapshot = BoardThemeContrastAuditSnapshot()
        let highContrastResult = snapshot.audit(preset: .highContrast)
        XCTAssertTrue(highContrastResult.passesThreshold)
        XCTAssertGreaterThan(highContrastResult.ratio, 10.0)
        XCTAssertEqual(highContrastResult.rating, .aaa)

        let results = snapshot.auditAll()
        XCTAssertEqual(results.count, TilePalettePreset.allCases.count)
        XCTAssertTrue(snapshot.passingPresets.contains(.highContrast))
    }

    func testPersistenceRoundTripAndNoOpSaveGuard() {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_theme_contrast_audit.v1"
        let store = UserDefaultsBoardThemeContrastAuditStore(userDefaults: defaults, key: key)
        let controller = BoardThemeContrastAuditController(store: store)

        XCTAssertTrue(controller.setMinimumContrastRatio(7.0))
        XCTAssertTrue(controller.setRequireHighContrastFallback(true))
        XCTAssertTrue(controller.recordAudit(for: .highContrast))
        XCTAssertEqual(controller.snapshot.lastAuditedPresetID, TilePalettePreset.highContrast.rawValue)
        XCTAssertNil(controller.lastError)

        let reloaded = BoardThemeContrastAuditController(store: store)
        XCTAssertEqual(reloaded.snapshot, controller.snapshot)
        reloaded.reset()
        XCTAssertEqual(reloaded.snapshot, BoardThemeContrastAuditSnapshot())

        let counting = CountingBoardThemeContrastAuditStore()
        let countingController = BoardThemeContrastAuditController(store: counting)
        XCTAssertTrue(countingController.setMinimumContrastRatio(4.5))
        XCTAssertTrue(countingController.setRequireHighContrastFallback(false))
        XCTAssertEqual(counting.saveCallCount, 0)
    }

    func testInvalidRatioAndSaveFailureHandling() {
        let store = CountingBoardThemeContrastAuditStore()
        let controller = BoardThemeContrastAuditController(store: store)

        XCTAssertFalse(controller.setMinimumContrastRatio(2.0))
        XCTAssertEqual(controller.lastError, .invalidMinimumRatio)
        XCTAssertFalse(controller.setMinimumContrastRatio(22.0))
        XCTAssertEqual(controller.lastError, .invalidMinimumRatio)
        XCTAssertFalse(controller.setMinimumContrastRatio(.nan))
        XCTAssertEqual(controller.lastError, .invalidMinimumRatio)
        XCTAssertEqual(store.saveCallCount, 0)

        store.shouldFailSave = true
        XCTAssertFalse(controller.setMinimumContrastRatio(6.0))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot.minimumContrastRatio, 4.5)
        controller.clearError()
        XCTAssertNil(controller.lastError)
    }

    func testCorruptedDataRejectedAndBlocksMutationsUntilReset() {
        let defaults = makeIsolatedDefaults()
        let key = "test.board_theme_contrast_audit.corrupted.v1"
        let store = UserDefaultsBoardThemeContrastAuditStore(userDefaults: defaults, key: key)

        defaults.set(Data("not-json".utf8), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? BoardThemeContrastAuditError, .corruptedData)
        }

        let invalidRatio = BoardThemeContrastAuditSnapshot(minimumContrastRatio: 99.0)
        defaults.set(try! JSONEncoder().encode(invalidRatio), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? BoardThemeContrastAuditError, .corruptedData)
        }

        let unknownPreset = BoardThemeContrastAuditSnapshot(lastAuditedPresetID: "unknownPreset")
        defaults.set(try! JSONEncoder().encode(unknownPreset), forKey: key)
        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? BoardThemeContrastAuditError, .corruptedData)
        }

        let counting = CountingBoardThemeContrastAuditStore()
        counting.shouldFailLoad = true
        let controller = BoardThemeContrastAuditController(store: counting)
        XCTAssertEqual(controller.lastError, .corruptedData)
        XCTAssertFalse(controller.setMinimumContrastRatio(5.5))
        XCTAssertFalse(controller.setRequireHighContrastFallback(true))
        XCTAssertFalse(controller.recordAudit(for: .classic))
        XCTAssertEqual(counting.saveCallCount, 0)

        controller.reset()
        XCTAssertNil(controller.lastError)
        XCTAssertTrue(controller.setMinimumContrastRatio(5.5))
        XCTAssertEqual(counting.saveCallCount, 1)
    }
}

private final class CountingBoardThemeContrastAuditStore: BoardThemeContrastAuditStore {
    var snapshot: BoardThemeContrastAuditSnapshot?
    var saveCallCount = 0
    var shouldFailLoad = false
    var shouldFailSave = false

    func load() throws -> BoardThemeContrastAuditSnapshot? {
        if shouldFailLoad {
            throw BoardThemeContrastAuditError.corruptedData
        }
        return snapshot
    }

    func save(_ snapshot: BoardThemeContrastAuditSnapshot) throws {
        saveCallCount += 1
        if shouldFailSave {
            throw BoardThemeContrastAuditError.saveFailed
        }
        self.snapshot = snapshot
    }

    func clear() {
        snapshot = nil
        shouldFailLoad = false
    }
}
