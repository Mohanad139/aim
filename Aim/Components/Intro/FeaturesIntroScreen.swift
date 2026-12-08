import SwiftUI

struct FeaturesIntroScreen: View {
  @EnvironmentObject private var themeManager: ThemeManager

  @State private var selectedFeature: Int = 0
  @State private var showContent: Bool = false

  let features = [
    Feature(
      systemName: "wave.3.right",
      title: "NFC Tags",
      description:
        "Tap your phone on an NFC tag to lock in or let go in a second. Tags cost a few dollars online."
    ),
    Feature(
      systemName: "qrcode",
      title: "QR Codes",
      description:
        "Scan a QR code to start or end a session. Stick codes where you work so locking in takes a deliberate step. Barcodes work too."
    ),
    Feature(
      systemName: "timer",
      title: "Auto Schedules",
      description:
        "Let sessions start on their own around your routine, for work, study, rest or anything else."
    ),
  ]

  var body: some View {
    VStack(spacing: 0) {
      // Header
      VStack(spacing: 8) {
        Text("What Aim Can Do")
          .font(.aimDisplay(30))
          .foregroundStyle(AimPalette.cream)
          .multilineTextAlignment(.center)
          .opacity(showContent ? 1 : 0)
          .offset(y: showContent ? 0 : -20)

        Text("Simple tools to keep your attention on target")
          .font(.system(size: 16))
          .foregroundStyle(AimPalette.muted)
          .multilineTextAlignment(.center)
          .opacity(showContent ? 1 : 0)
          .offset(y: showContent ? 0 : -20)
      }

      Spacer()

      // Feature selector and display
      VStack(spacing: 0) {
        // Icon selector
        HStack(spacing: 24) {
          ForEach(0..<features.count, id: \.self) { index in
            Button(action: {
              withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selectedFeature = index
              }
            }) {
              AimGlyph(
                systemName: features[index].systemName,
                size: 60,
                tint: selectedFeature == index ? themeManager.themeColor : AimPalette.muted,
                filled: selectedFeature == index
              )
              .scaleEffect(selectedFeature == index ? 1.08 : 1.0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(features[index].title)
            .accessibilityAddTraits(selectedFeature == index ? .isSelected : [])
          }
        }
        .opacity(showContent ? 1 : 0)
        .padding(.bottom, 50)

        // Feature content
        VStack(spacing: 30) {
          // Feature icon
          ZStack {
            ReticleArcs()
              .stroke(
                themeManager.themeColor.opacity(0.35),
                style: StrokeStyle(lineWidth: 6, lineCap: .round))
              .frame(width: 150, height: 150)
            AimGlyph(systemName: features[selectedFeature].systemName, size: 96)
          }
          .transition(.scale.combined(with: .opacity))
            .id("icon-\(selectedFeature)")

          // Feature text
          VStack(spacing: 12) {
            Text(features[selectedFeature].title)
              .font(.aimDisplay(24))
              .foregroundStyle(AimPalette.cream)
              .multilineTextAlignment(.center)
              .transition(.opacity)
              .id("title-\(selectedFeature)")

            Text(features[selectedFeature].description)
              .font(.system(size: 17))
              .foregroundStyle(AimPalette.muted)
              .multilineTextAlignment(.center)
              .lineSpacing(4)
              .padding(.horizontal, 32)
              .transition(.opacity)
              .id("description-\(selectedFeature)")
          }
        }
        .opacity(showContent ? 1 : 0)
      }

      Spacer()

      // Tap indicator
      HStack(spacing: 6) {
        Image(systemName: "hand.tap.fill")
          .font(.system(size: 14))
          .foregroundStyle(AimPalette.faint)
        Text("Tap an icon to learn more")
          .font(.system(size: 14))
          .foregroundStyle(AimPalette.muted)
      }
      .opacity(showContent ? 0.7 : 0)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .onAppear {
      withAnimation(.easeOut(duration: 0.3)) {
        showContent = true
      }
    }
  }
}

struct Feature: Identifiable {
  let id = UUID()
  let systemName: String
  let title: String
  let description: String
}

#Preview {
  FeaturesIntroScreen()
    .aimBackground()
    .environmentObject(ThemeManager.shared)
}
