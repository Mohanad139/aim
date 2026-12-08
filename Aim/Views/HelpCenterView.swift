import SwiftUI

struct HelpTopic: Identifiable {
  let id: String
  let icon: String
  let title: String
  let steps: [String]
}

enum HelpTopics {
  static let all: [HelpTopic] = [
    HelpTopic(
      id: "start", icon: "sparkles", title: "Getting started",
      steps: [
        "Allow Screen Time access when Aim asks. Aim can't block anything without it.",
        "Create a profile and pick the apps, categories and websites it should block.",
        "Choose how a session starts and stops: NFC tag, QR code, timer or schedule.",
        "Start the profile. Blocked apps show the Aim screen until you stop the session.",
      ]),
    HelpTopic(
      id: "nfc", icon: "wave.3.right", title: "Using an NFC tag",
      steps: [
        "Any NTAG213 or NTAG215 sticker works. You can buy them from the stores in Settings.",
        "In your profile, choose NFC as the way to start and stop.",
        "Hold the top edge of your iPhone over the tag until it vibrates.",
        "Keep the tag somewhere you have to walk to, so stopping a session takes effort.",
      ]),
    HelpTopic(
      id: "qr", icon: "qrcode", title: "Using a QR code",
      steps: [
        "Choose QR code in your profile. Aim shows a code you can share, save or print.",
        "You can also use any barcode or QR code you already have.",
        "Scan the same code to stop the session.",
      ]),
    HelpTopic(
      id: "lost", icon: "exclamationmark.triangle", title: "Lost your tag or QR code",
      steps: [
        "Open Aim and tap Emergency on the active session. It stops the session without the tag.",
        "You get 3 emergency unblocks every 4 weeks.",
        "Once the session is stopped, edit the profile and add a new tag or QR code.",
        "Keep Allow Emergency Unblocks on in your profiles unless you are sure you won't need it.",
      ]),
    HelpTopic(
      id: "native", icon: "safari", title: "Blocking Safari and Apple apps",
      steps: [
        "Apple apps like Safari don't always show inside the categories in the app picker.",
        "Open the app picker in your profile and type the app's name in the search bar.",
        "Select it from the results, then save the profile.",
        "To block only some websites, select them in the picker and turn on Also Block Sites in Safari.",
      ]),
    HelpTopic(
      id: "stuck", icon: "wrench.and.screwdriver", title: "Apps still blocked after stopping",
      steps: [
        "Open Settings in Aim and tap Clear Stuck Blocks.",
        "If that doesn't help, restart your iPhone.",
        "Still stuck? Email support with what you see.",
      ]),
  ]
}

struct HelpCenterView: View {
  @EnvironmentObject var themeManager: ThemeManager

  var body: some View {
    List {
      ForEach(HelpTopics.all) { topic in
        Section {
          DisclosureGroup {
            VStack(alignment: .leading, spacing: 10) {
              ForEach(Array(topic.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                  Text("\(index + 1)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(themeManager.themeColor)
                    .frame(width: 16)
                  Text(step)
                    .font(.callout)
                    .foregroundStyle(AimPalette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                }
              }
            }
            .padding(.vertical, 6)
          } label: {
            HStack(spacing: 12) {
              AimGlyph(systemName: topic.icon, size: 32)
              Text(topic.title)
                .font(.body.weight(.medium))
                .foregroundStyle(AimPalette.cream)
            }
          }
          .tint(themeManager.themeColor)
        }
        .listRowBackground(AimPalette.inkRaised)
      }

      Section {
        Link(destination: AimInfo.supportMailURL()) {
          HStack {
            VStack(alignment: .leading, spacing: 2) {
              Text("Email support")
                .foregroundStyle(AimPalette.cream)
              Text(AimInfo.supportEmail)
                .font(.caption)
                .foregroundStyle(AimPalette.muted)
            }
            Spacer()
            Image(systemName: "envelope")
              .foregroundStyle(themeManager.themeColor)
          }
        }
      } footer: {
        Text("Your app and iOS version are added to the email so we can help faster.")
          .foregroundStyle(AimPalette.faint)
      }
      .listRowBackground(AimPalette.inkRaised)
    }
    .scrollContentBackground(.hidden)
    .aimBackground()
    .navigationTitle("Help Center")
    .navigationBarTitleDisplayMode(.inline)
  }
}

#Preview {
  NavigationStack {
    HelpCenterView()
      .environmentObject(ThemeManager.shared)
  }
}
