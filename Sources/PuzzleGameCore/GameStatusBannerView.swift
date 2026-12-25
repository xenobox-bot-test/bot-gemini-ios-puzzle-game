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

    public var accessibilityLabel: String {
        switch banner.kind {
        case .saveError:
            return "Save error: \(banner.message)"
        case .restoreFallback:
            return "Restore notice: \(banner.message)"
        case .dailyChallenge:
            return "Daily challenge: \(banner.message)"
        }
    }

    public var dismissButtonAccessibilityLabel: String {
        switch banner.kind {
        case .saveError:
            return "Dismiss save error"
        case .restoreFallback:
            return "Dismiss restore notice"
        case .dailyChallenge:
            return "Dismiss daily challenge"
        }
    }

    public var dismissButtonAccessibilityHint: String {
        switch banner.kind {
        case .saveError:
            return "Hides the save error banner"
        case .restoreFallback:
            return "Hides the restore notice banner"
        case .dailyChallenge:
            return "Hides the daily challenge banner"
        }
    }

    public var systemImageName: String {
        switch banner.kind {
        case .saveError:
            return "exclamationmark.triangle.fill"
        case .restoreFallback:
            return "arrow.counterclockwise.circle.fill"
        case .dailyChallenge:
            return "calendar.badge.clock"
        }
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImageName)
                .foregroundColor(foregroundColor)
                .accessibilityHidden(true)
            Text(banner.message)
                .font(.footnote)
                .fontWeight(.medium)
                .foregroundColor(foregroundColor)
            Spacer()
            if banner.isDismissible {
                Button("Dismiss", action: onDismiss)
                    .font(.caption)
                    .accessibilityLabel(dismissButtonAccessibilityLabel)
                    .accessibilityHint(dismissButtonAccessibilityHint)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(backgroundColor)
        .cornerRadius(8)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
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
