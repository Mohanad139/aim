import SwiftUI

/// Primary launcher: a flat theme-color capsule with ink text. The name is historical;
/// there is no shimmer any more.
struct ShimmerLauncherButton: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let title: String
  let iconName: String
  let imageName: String?
  let height: CGFloat
  let isEnabled: Bool
  let accessibilityLabel: String
  let action: () -> Void

  init(
    title: String,
    iconName: String = "play.fill",
    imageName: String? = nil,
    height: CGFloat = 64,
    isEnabled: Bool = true,
    accessibilityLabel: String,
    action: @escaping () -> Void
  ) {
    self.title = title
    self.iconName = iconName
    self.imageName = imageName
    self.height = height
    self.isEnabled = isEnabled
    self.accessibilityLabel = accessibilityLabel
    self.action = action
  }

  private var symbol: String {
    imageName == nil ? iconName : aimSymbolForLegacyAsset(imageName, fallback: iconName)
  }

  var body: some View {
    Button(action: action) {
      HStack(spacing: 10) {
        Image(systemName: symbol)
          .font(.system(size: 18, weight: .bold))

        Text(title)
          .font(.system(size: 18, weight: .semibold))
      }
      .foregroundStyle(isEnabled ? AimPalette.onAccent : AimPalette.muted)
      .frame(maxWidth: .infinity)
      .frame(height: max(52, height))
      .background(
        Capsule().fill(isEnabled ? themeManager.themeColor : AimPalette.inkHigh)
      )
      .overlay(
        Capsule().strokeBorder(isEnabled ? .clear : AimPalette.hairline, lineWidth: 1)
      )
      .contentShape(Capsule())
    }
    .buttonStyle(LauncherButtonStyle())
    .disabled(!isEnabled)
    .accessibilityLabel(Text(accessibilityLabel))
  }
}

struct LauncherButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? 0.96 : 1)
      .animation(
        .spring(response: 0.22, dampingFraction: 0.72),
        value: configuration.isPressed
      )
  }
}
