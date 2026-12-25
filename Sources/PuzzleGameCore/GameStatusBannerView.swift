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

    public var titleText: String {
        switch banner.kind {
        case .saveError:
            return "Save Error"
        case .restoreFallback:
            return "Restore Notice"
        case .dailyChallenge:
            return "Daily Challenge"
        }
    }

    public var borderColor: Color {
        foregroundColor.opacity(0.35)
    }

    public var trimmedMessage: String {
        banner.message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public var hasMessage: Bool {
        !trimmedMessage.isEmpty
    }

    public var iconChipBackgroundColor: Color {
        foregroundColor.opacity(0.14)
    }

    public var dismissButtonBackgroundColor: Color {
        foregroundColor.opacity(0.14)
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImageName)
                .font(.caption.weight(.semibold))
                .foregroundColor(foregroundColor)
                .padding(6)
                .background(iconChipBackgroundColor)
                .clipShape(Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(titleText)
                    .font(.caption2.weight(.bold))
                    .foregroundColor(foregroundColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(foregroundColor.opacity(0.12))
                    .clipShape(Capsule())
                if hasMessage {
                    Text(trimmedMessage)
                        .font(.footnote)
                        .fontWeight(.medium)
                        .foregroundColor(foregroundColor)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 4)
            if banner.isDismissible {
                Button("Dismiss", action: onDismiss)
                    .buttonStyle(PlainButtonStyle())
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(dismissButtonBackgroundColor)
                    .foregroundColor(foregroundColor)
                    .clipShape(Capsule())
                    .accessibilityLabel(dismissButtonAccessibilityLabel)
                    .accessibilityHint(dismissButtonAccessibilityHint)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(backgroundColor)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(borderColor, lineWidth: 1)
        )
        .cornerRadius(10)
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
