#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct GameStatusBannerView: View {
    public let banner: GameStatusBanner
    public let onDismiss: () -> Void

    public init(banner: GameStatusBanner, onDismiss: @escaping () -> Void) {
        self.banner = banner
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(banner.message)
                .font(.footnote)
                .fontWeight(.medium)
                .foregroundColor(foregroundColor)
            Spacer()
            if banner.isDismissible {
                Button("Dismiss", action: onDismiss)
                    .font(.caption)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(backgroundColor)
        .cornerRadius(8)
    }

    private var backgroundColor: Color {
        switch banner.kind {
        case .saveError:
            return Color.red.opacity(0.15)
        case .restoreFallback:
            return Color.orange.opacity(0.18)
        case .dailyChallenge:
            return Color.blue.opacity(0.14)
        }
    }

    private var foregroundColor: Color {
        switch banner.kind {
        case .saveError:
            return .red
        case .restoreFallback:
            return .orange
        case .dailyChallenge:
            return .blue
        }
    }
}
#endif
