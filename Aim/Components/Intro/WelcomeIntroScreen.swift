import SwiftUI

struct WelcomeIntroScreen: View {
  @EnvironmentObject private var themeManager: ThemeManager
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  @State private var reticleFill: Double = 0
  @State private var showDot: Bool = false
  @State private var showContent: Bool = false
  @State private var glow: Bool = false

  var body: some View {
    VStack(spacing: 0) {
      // Heading
      VStack(spacing: 10) {
        Text("Welcome to Aim")
          .font(.aimDisplay(32))
          .foregroundStyle(AimPalette.cream)
          .multilineTextAlignment(.center)
          .opacity(showContent ? 1 : 0)
          .offset(y: showContent ? 0 : -16)

        Text("Aim your attention at what matters.")
          .font(.system(size: 16))
          .foregroundStyle(AimPalette.muted)
          .multilineTextAlignment(.center)
          .opacity(showContent ? 1 : 0)
          .offset(y: showContent ? 0 : -16)
      }
      .padding(.top, 12)

      Spacer(minLength: 24)

      // The reticle draws itself in, then the center dot locks on.
      ZStack {
        Circle()
          .fill(
            RadialGradient(
              colors: [themeManager.themeColor.opacity(glow ? 0.22 : 0.08), .clear],
              center: .center, startRadius: 10, endRadius: 180)
          )

        ReticleArcs(fill: 1)
          .stroke(AimPalette.hairline, style: StrokeStyle(lineWidth: 22, lineCap: .round))
          .frame(width: 240, height: 240)

        ReticleArcs(fill: reticleFill)
          .stroke(
            themeManager.themeColor, style: StrokeStyle(lineWidth: 22, lineCap: .round)
          )
          .frame(width: 240, height: 240)

        Circle()
          .fill(themeManager.themeColor)
          .frame(width: 240 * 240 / 744, height: 240 * 240 / 744)
          .scaleEffect(showDot ? 1 : 0.2)
          .opacity(showDot ? 1 : 0)
      }
      .frame(height: 340)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("Aim")

      Spacer(minLength: 24)

      // Message text
      Text(
        "Your attention is yours. Block the noise and point it where you choose."
      )
      .font(.system(size: 18, weight: .medium))
      .foregroundStyle(AimPalette.muted)
      .multilineTextAlignment(.center)
      .lineSpacing(4)
      .padding(.horizontal, 24)
      .opacity(showContent ? 1 : 0)
      .offset(y: showContent ? 0 : 16)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .onAppear {
      guard !reduceMotion else {
        reticleFill = 1
        showDot = true
        showContent = true
        glow = true
        return
      }

      withAnimation(.easeOut(duration: 0.35)) {
        showContent = true
      }

      withAnimation(.easeInOut(duration: 0.6).delay(0.05)) {
        reticleFill = 1
      }

      withAnimation(.spring(response: 0.35, dampingFraction: 0.7).delay(0.5)) {
        showDot = true
      }

      withAnimation(.easeInOut(duration: 2.4).delay(0.7).repeatForever(autoreverses: true)) {
        glow = true
      }
    }
  }
}

#Preview {
  WelcomeIntroScreen()
    .aimBackground()
    .environmentObject(ThemeManager.shared)
}
