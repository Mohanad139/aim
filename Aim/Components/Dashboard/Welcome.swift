import SwiftUI

struct Welcome: View {
  @EnvironmentObject var themeManager: ThemeManager
  let onGuidedTap: () -> Void
  let onAdvancedTap: () -> Void

  @State private var showStrategies = false

  private let featuredGlyphs = ["wave.3.right", "qrcode", "hand.tap", "timer"]

  var body: some View {
    VStack(spacing: 38) {
      strategyShowcase

      VStack(spacing: 14) {
        Text("First Steps")
          .font(.aimDisplay(26))
          .foregroundColor(AimPalette.cream)

        Text(
          "Begin with your first profile. Set it up in a minute, or tune every detail. It's up to you."
        )
        .font(.subheadline)
        .foregroundColor(.secondary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 8)

        ShimmerLauncherButton(
          title: "New Profile",
          iconName: "brain.head.profile",
          height: 56,
          accessibilityLabel: "Set up a profile step by step",
          action: onGuidedTap
        )
        .padding(.top, 6)

        Button(action: onAdvancedTap) {
          Text("Open the full editor")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(themeManager.themeColor)
        }
        .buttonStyle(.plain)
      }
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 22)
    .onAppear {
      showStrategies = true
    }
  }

  private var strategyShowcase: some View {
    ZStack {
      ReticleMark(color: themeManager.themeColor, fill: showStrategies ? 1 : 0)
        .frame(width: 150, height: 150)
        .animation(.easeOut(duration: 0.5), value: showStrategies)

      ForEach(Array(featuredGlyphs.enumerated()), id: \.offset) { index, symbol in
        let angle = Double(index) * 90 - 45
        AimGlyph(systemName: symbol, size: 42)
          .offset(
            x: cos(angle * .pi / 180) * (showStrategies ? 128 : 60),
            y: sin(angle * .pi / 180) * (showStrategies ? 72 : 40)
          )
          .opacity(showStrategies ? 1 : 0)
          .animation(.spring(duration: 0.4).delay(0.1 + Double(index) * 0.05), value: showStrategies)
      }
    }
    .frame(maxWidth: 320)
    .frame(height: 190)
    .accessibilityElement(children: .combine)
    .accessibilityLabel("Ways to lock in")
  }
}

#Preview {
  ZStack {
    Color.gray.opacity(0.1).ignoresSafeArea()

    Welcome(
      onGuidedTap: { print("Guided tapped") },
      onAdvancedTap: { print("Advanced tapped") }
    )
    .padding(.horizontal)
    .environmentObject(ThemeManager.shared)
  }
}
