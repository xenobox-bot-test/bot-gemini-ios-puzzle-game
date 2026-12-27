import Foundation

public struct TileMergeHeatmapCoordinate: Codable, Equatable, Hashable, Sendable {
    public let row: Int
    public let column: Int

    public init(row: Int, column: Int) {
        self.row = row
        self.column = column
    }
}

public enum TileMergeHeatmapBounds {
    public static let boardSizeRange = 2...8
}

public struct TileMergeHeatmapSnapshot: Codable, Equatable, Sendable {
    public let boardSize: Int
    public let counts: [Int]

    public init(boardSize: Int = 4, counts: [Int]? = nil) {
        let clampedSize = min(max(boardSize, TileMergeHeatmapBounds.boardSizeRange.lowerBound), TileMergeHeatmapBounds.boardSizeRange.upperBound)
        let expectedCount = clampedSize * clampedSize
        self.boardSize = clampedSize
        if let counts, counts.count == expectedCount {
            self.counts = counts.map { max(0, $0) }
        } else {
            self.counts = Array(repeating: 0, count: expectedCount)
        }
    }

    public var totalMerges: Int {
        counts.reduce(0) { sum, value in
            let (next, overflow) = sum.addingReportingOverflow(value)
            return overflow ? Int.max : next
        }
    }

    public var maxCellMerges: Int {
        counts.max() ?? 0
    }

    public var isEmpty: Bool {
        counts.allSatisfy { $0 == 0 }
    }

    public var hottestCoordinate: TileMergeHeatmapCoordinate? {
        guard let maxVal = counts.max(), maxVal > 0, let index = counts.firstIndex(of: maxVal) else {
            return nil
        }
        return TileMergeHeatmapCoordinate(row: index / boardSize, column: index % boardSize)
    }

    public func isValidCoordinate(row: Int, column: Int) -> Bool {
        row >= 0 && row < boardSize && column >= 0 && column < boardSize
    }

    public func count(row: Int, column: Int) -> Int {
        guard isValidCoordinate(row: row, column: column) else {
            return 0
        }
        return counts[row * boardSize + column]
    }

    public func normalizedIntensity(row: Int, column: Int) -> Double {
        let maxVal = maxCellMerges
        guard maxVal > 0 else {
            return 0
        }
        return Double(count(row: row, column: column)) / Double(maxVal)
    }
}

public enum TileMergeHeatmapError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidBoardSize
    case outOfBounds
    case invalidCount
    case countOverflow

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile merge heatmap could not be loaded."
        case .saveFailed:
            return "Tile merge heatmap could not be saved."
        case .invalidBoardSize:
            return "Board size must be between 2 and 8."
        case .outOfBounds:
            return "Tile coordinate is outside the board."
        case .invalidCount:
            return "Merge count must not be negative."
        case .countOverflow:
            return "Merge count exceeds the supported maximum."
        }
    }
}

public protocol TileMergeHeatmapStore: AnyObject {
    func load() throws -> TileMergeHeatmapSnapshot?
    func save(_ snapshot: TileMergeHeatmapSnapshot) throws
    func clear()
}

public final class InMemoryTileMergeHeatmapStore: TileMergeHeatmapStore {
    private var snapshot: TileMergeHeatmapSnapshot?

    public init(initialSnapshot: TileMergeHeatmapSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileMergeHeatmapSnapshot? {
        snapshot
    }

    public func save(_ snapshot: TileMergeHeatmapSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsTileMergeHeatmapStore: TileMergeHeatmapStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_merge_heatmap.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileMergeHeatmapSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            let decoded = try decoder.decode(TileMergeHeatmapSnapshot.self, from: data)
            guard TileMergeHeatmapBounds.boardSizeRange.contains(decoded.boardSize),
                  decoded.counts.count == decoded.boardSize * decoded.boardSize,
                  decoded.counts.allSatisfy({ $0 >= 0 }) else {
                throw TileMergeHeatmapError.corruptedData
            }
            return decoded
        } catch let error as TileMergeHeatmapError {
            throw error
        } catch {
            throw TileMergeHeatmapError.corruptedData
        }
    }

    public func save(_ snapshot: TileMergeHeatmapSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileMergeHeatmapError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileMergeHeatmapController {
    private let store: TileMergeHeatmapStore
    public private(set) var snapshot: TileMergeHeatmapSnapshot
    public private(set) var lastError: TileMergeHeatmapError?

    public init(
        store: TileMergeHeatmapStore = InMemoryTileMergeHeatmapStore(),
        defaultBoardSize: Int = 4
    ) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
            } else {
                self.snapshot = TileMergeHeatmapSnapshot(boardSize: defaultBoardSize)
            }
            self.lastError = nil
        } catch let error as TileMergeHeatmapError {
            self.snapshot = TileMergeHeatmapSnapshot(boardSize: defaultBoardSize)
            self.lastError = error
        } catch {
            self.snapshot = TileMergeHeatmapSnapshot(boardSize: defaultBoardSize)
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordMerge(row: Int, column: Int, count: Int = 1) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isValidCoordinate(row: row, column: column) else {
            lastError = .outOfBounds
            return false
        }
        guard count >= 0 else {
            lastError = .invalidCount
            return false
        }
        guard count > 0 else {
            return false
        }
        let index = row * snapshot.boardSize + column
        let (nextCount, overflow) = snapshot.counts[index].addingReportingOverflow(count)
        guard !overflow else {
            lastError = .countOverflow
            return false
        }
        var updatedCounts = snapshot.counts
        updatedCounts[index] = nextCount
        return persist(TileMergeHeatmapSnapshot(boardSize: snapshot.boardSize, counts: updatedCounts))
    }

    @discardableResult
    public func resizeBoard(to newSize: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard TileMergeHeatmapBounds.boardSizeRange.contains(newSize) else {
            lastError = .invalidBoardSize
            return false
        }
        guard newSize != snapshot.boardSize else {
            return false
        }
        return persist(TileMergeHeatmapSnapshot(boardSize: newSize))
    }

    public func reset() {
        store.clear()
        snapshot = TileMergeHeatmapSnapshot(boardSize: snapshot.boardSize)
        lastError = nil
    }

    private func persist(_ updated: TileMergeHeatmapSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard updated != snapshot else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileMergeHeatmapError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum TileMergeHeatmapVisualState: String, Equatable, Sendable {
    case empty
    case active
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileMergeHeatmapCardView: View {
    public let snapshot: TileMergeHeatmapSnapshot

    public init(snapshot: TileMergeHeatmapSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: TileMergeHeatmapVisualState {
        snapshot.isEmpty ? .empty : .active
    }

    public var accessibilitySummary: String {
        guard let hot = snapshot.hottestCoordinate else {
            return "Tile merge heatmap empty"
        }
        return "\(snapshot.totalMerges) merges recorded; hottest cell row \(hot.row + 1), column \(hot.column + 1)"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tile Merge Heatmap")
                .font(.headline)
            VStack(spacing: 4) {
                ForEach(0..<snapshot.boardSize, id: \.self) { row in
                    HStack(spacing: 4) {
                        ForEach(0..<snapshot.boardSize, id: \.self) { column in
                            let intensity = snapshot.normalizedIntensity(row: row, column: column)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.orange.opacity(0.12 + intensity * 0.88))
                                .frame(minWidth: 20, minHeight: 20)
                                .accessibilityLabel("Row \(row + 1) column \(column + 1): \(snapshot.count(row: row, column: column)) merges")
                        }
                    }
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileMergeHeatmapErrorBannerView: View {
    public let error: TileMergeHeatmapError
    public let onReset: () -> Void

    public init(error: TileMergeHeatmapError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset tile merge heatmap")
        }
        .padding(10)
    }
}
#endif
