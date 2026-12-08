import SwiftUI

struct IntroStepper: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let currentStep: Int
  let totalSteps: Int
  let onNext: () -> Void
  let onBack: () -> Void
  let nextButtonTitle: String
  let showBackButton: Bool

  @State private var buttonsVisible: Bool = false

  init(
    currentStep: Int,
    totalSteps: Int,
    onNext: @escaping () -> Void,
    onBack: @escaping () -> Void,
    nextButtonTitle: String = "Next",
    showBackButton: Bool = true
  ) {
    self.currentStep = currentStep
    self.totalSteps = totalSteps
    self.onNext = onNext
    self.onBack = onBack
    self.nextButtonTitle = nextButtonTitle
    self.showBackButton = showBackButton
  }

  var body: some View {
    VStack(spacing: 16) {
      // Buttons
      HStack(spacing: 12) {
        // Back button
        if showBackButton && currentStep > 0 {
          Button(action: onBack) {
            HStack {
              Image(systemName: "chevron.left")
                .font(.system(size: 14, weight: .semibold))
              Text("Back")
                .font(.system(size: 16, weight: .semibold))
            }
            .foregroundStyle(AimPalette.cream)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(AimPalette.inkRaised, in: Capsule())
            .overlay(Capsule().strokeBorder(AimPalette.hairline, lineWidth: 1))
            .contentShape(Capsule())
          }
          .buttonStyle(LauncherButtonStyle())
          .transition(.scale.combined(with: .opacity))
        }

        // Next/Continue button
        Button(action: onNext) {
          HStack {
            Text(nextButtonTitle)
              .font(.system(size: 16, weight: .semibold))
            Image(systemName: "chevron.right")
              .font(.system(size: 14, weight: .semibold))
          }
          .foregroundStyle(AimPalette.onAccent)
          .frame(maxWidth: .infinity)
          .frame(height: 52)
          .background(themeManager.themeColor, in: Capsule())
          .contentShape(Capsule())
        }
        .buttonStyle(LauncherButtonStyle())
      }
      .opacity(buttonsVisible ? 1 : 0)
      .offset(y: buttonsVisible ? 0 : 20)
    }
    .padding(.horizontal, 20)
    .padding(.top, 30)
    .padding(.bottom, 20)
    .onAppear {
      withAnimation(.easeOut(duration: 0.5).delay(0.2)) {
        buttonsVisible = true
      }
    }

    // Progress dots
    HStack(spacing: 8) {
      ForEach(0..<totalSteps, id: \.self) { index in
        Capsule()
          .fill(
            index == currentStep ? themeManager.themeColor : AimPalette.faint
          )
          .frame(width: index == currentStep ? 22 : 7, height: 7)
          .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentStep)
      }
    }
    .padding(.bottom, 8)
  }
}

#Preview {
  VStack {
    Spacer()

    IntroStepper(
      currentStep: 0,
      totalSteps: 3,
      onNext: { print("Next") },
      onBack: { print("Back") },
      nextButtonTitle: "Next",
      showBackButton: true
    )
  }
  .aimBackground()
  .environmentObject(ThemeManager.shared)
}
