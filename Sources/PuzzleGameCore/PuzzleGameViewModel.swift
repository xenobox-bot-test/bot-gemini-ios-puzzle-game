#if canImport(Combine) && canImport(SwiftUI)
import Combine
import Foundation
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public final class PuzzleGameViewModel: ObservableObject {
    @Published public private(set) var rootState: PuzzleRootState
    @Published public private(set) var activeDailyDateIdentifier: String?
    @Published public private(set) var lastRestoreError: GamePersistenceError?
    @Published public private(set) var lastSaveError: Error?
    @Published public private(set) var activeBanner: GameStatusBanner?

    public let dispatcher: PuzzleGameActionDispatcher

    public init(coordinator: PuzzleGameCoordinator) {
        self.dispatcher = PuzzleGameActionDispatcher(coordinator: coordinator)
        self.rootState = coordinator.currentRootState
        self.activeDailyDateIdentifier = coordinator.activeDailyDateIdentifier
        self.lastRestoreError = coordinator.lastRestoreError
        self.lastSaveError = coordinator.lastSaveError
        self.activeBanner = dispatcher.activeBanner
    }

    public func send(_ action: PuzzleGameAction) {
        rootState = dispatcher.dispatch(action)
        activeDailyDateIdentifier = dispatcher.coordinator.activeDailyDateIdentifier
        lastRestoreError = dispatcher.coordinator.lastRestoreError
        lastSaveError = dispatcher.coordinator.lastSaveError
        activeBanner = dispatcher.activeBanner
    }

    public func dismissActiveBanner() {
        guard let banner = activeBanner else {
            return
        }
        send(.dismissBanner(banner.kind.key))
    }

    public func handleDrag(dx: Double, dy: Double) {
        send(.swipe(SwipeVector(dx: dx, dy: dy)))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PuzzleGameScreen: View {
    @ObservedObject private var viewModel: PuzzleGameViewModel

    public init(viewModel: PuzzleGameViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: 12) {
            if let banner = viewModel.activeBanner {
                GameStatusBannerView(
                    banner: banner,
                    onDismiss: { viewModel.dismissActiveBanner() }
                )
            }
            PuzzleRootView(
                state: viewModel.rootState,
                onUndo: { viewModel.send(.undo) },
                onReset: { viewModel.send(.startNewGame) },
                onSelectSize: { viewModel.send(.selectBoardSize($0)) }
            )
            .gesture(
                DragGesture(minimumDistance: 12)
                    .onEnded { value in
                        viewModel.handleDrag(
                            dx: Double(value.translation.width),
                            dy: Double(value.translation.height)
                        )
                    }
            )
        }
    }
}
#endif
