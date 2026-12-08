import SwiftUI

struct HomeAlertsView: View {
  let alerts: [HomeAlert]
  let onAlertTapped: (HomeAlert) -> Void

  var body: some View {
    if !alerts.isEmpty {
      VStack(spacing: 10) {
        ForEach(alerts) { alert in
          Button {
            onAlertTapped(alert)
          } label: {
            HomeAlertCard(alert: alert)
          }
          .buttonStyle(.plain)
        }
      }
    }
  }
}

private struct HomeAlertCard: View {
  let alert: HomeAlert

  var body: some View {
    HStack(spacing: 14) {
      AimGlyph(systemName: alert.iconName, size: 40, tint: .red)
      VStack(alignment: .leading, spacing: 2) {
        Text(alert.title)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(AimPalette.cream)
          .lineLimit(2)
        Text(alert.message)
          .font(.caption)
          .foregroundStyle(AimPalette.muted)
          .lineLimit(2)
      }
      Spacer(minLength: 0)
      Image(systemName: "chevron.right")
        .font(.footnote.weight(.semibold))
        .foregroundStyle(AimPalette.faint)
    }
    .aimCard(padding: 14, radius: 18)
    .overlay(
      RoundedRectangle(cornerRadius: 18, style: .continuous)
        .strokeBorder(Color.red.opacity(0.45), lineWidth: 1)
    )
    .accessibilityElement(children: .combine)
    .accessibilityLabel(alert.title)
    .accessibilityHint(alert.message)
  }
}

struct HomeAlertDetailView: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject var themeManager: ThemeManager

  let alert: HomeAlert
  let disabledReason: String?
  let onPrimaryAction: () -> Void

  private var canRunPrimaryAction: Bool { disabledReason == nil }

  var body: some View {
    NavigationStack {
      ContentSizedSheetScrollView {
        VStack(spacing: 22) {
          Image(systemName: alert.iconName)
            .font(.system(size: 50, weight: .semibold))
            .foregroundStyle(.red)
            .frame(width: 104, height: 104)

          VStack(spacing: 10) {
            Text(alert.title)
              .font(.title2.weight(.bold))
              .foregroundStyle(.primary)
              .multilineTextAlignment(.center)

            Text(alert.detailMessage)
              .font(.body)
              .foregroundStyle(.secondary)
              .multilineTextAlignment(.center)
              .fixedSize(horizontal: false, vertical: true)
          }
          .padding(.horizontal, 8)

          if let disabledReason {
            Text(disabledReason)
              .font(.footnote)
              .foregroundStyle(.secondary)
              .padding(12)
              .frame(maxWidth: .infinity, alignment: .leading)
              .background(
                Color(.secondarySystemBackground),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
              )
          }

          ActionButton(
            title: alert.primaryActionTitle,
            backgroundColor: themeManager.themeColor,
            isDisabled: !canRunPrimaryAction,
            action: runPrimaryAction
          )
        }
        .padding(24)
      }
      .navigationTitle("Details")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button {
            dismiss()
          } label: {
            Image(systemName: "xmark")
          }
          .accessibilityLabel("Cancel")
        }
      }
    }
  }

  private func runPrimaryAction() {
    onPrimaryAction()
    dismiss()
  }
}

#Preview {
  HomeAlertsView(
    alerts: [
      HomeAlert(
        type: .screenTimeAccess,
        title: "Aim lost Screen Time access",
        message: "Blocking is off until you allow access again.",
        detailMessage:
          "Aim needs Screen Time access to block apps and websites. Grant access again to restore blocking.",
        primaryActionTitle: "Restore Access",
        iconName: "exclamationmark.shield.fill"
      )
    ],
    onAlertTapped: { _ in }
  )
  .padding()
  .environmentObject(ThemeManager.shared)
}
