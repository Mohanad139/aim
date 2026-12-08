import SwiftUI

struct StrictNFCWriteWarningView: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let profileName: String
  let onCancel: () -> Void
  let onContinue: () -> Void

  var body: some View {
    ScrollView {
      VStack(spacing: 24) {
        AimGlyph(systemName: "stop.fill", size: 88)

        VStack(spacing: 12) {
          Text("Hold On Before Writing")
            .font(.aimDisplay(24))
            .foregroundStyle(AimPalette.cream)
            .multilineTextAlignment(.center)

          strictModeWarning
            .font(.body)
            .foregroundStyle(AimPalette.muted)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

          Text(convenienceText)
            .font(.footnote)
            .foregroundStyle(AimPalette.faint)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }

        VStack(spacing: 12) {
          ActionButton(
            title: "Never mind",
            backgroundColor: themeManager.themeColor,
            iconName: "xmark"
          ) {
            onCancel()
          }

          Button(action: onContinue) {
            Text("Continue")
              .font(.headline)
              .foregroundStyle(AimPalette.cream)
              .frame(maxWidth: .infinity)
              .frame(height: 52)
              .background(
                AimPalette.inkRaised, in: RoundedRectangle(cornerRadius: 16, style: .continuous)
              )
              .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                  .strokeBorder(AimPalette.hairline, lineWidth: 1)
              )
          }
          .buttonStyle(.plain)
        }
      }
      .padding(24)
      .frame(maxWidth: .infinity)
    }
    .aimBackground()
  }

  private var strictModeWarning: Text {
    let baseText = Text(
      "\(profileName) already unlocks with an NFC tag. "
    )

    return baseText
      + Text("Leave that tag as it is")
      .fontWeight(.bold)
      + Text(
        ". Rewriting it can change what Aim reads later and may stop this profile from unlocking. You do not need to create another NFC tag for this profile."
      )
  }

  private var convenienceText: String {
    return
      "This only creates a convenience shortcut: scan the tag, tap the iOS notification, and Aim opens this profile for you."
  }
}

#Preview {
  StrictNFCWriteWarningView(
    profileName: "Deep Work",
    onCancel: {},
    onContinue: {}
  )
  .environmentObject(ThemeManager())
}
