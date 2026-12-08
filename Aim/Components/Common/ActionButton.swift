import SwiftUI
import UIKit

/// Primary button: a flat, solid capsule in the theme color (or the given color) with ink text.
struct ActionButton: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let title: String
  let backgroundColor: Color?
  let iconName: String?
  let iconColor: Color?
  let isLoading: Bool
  let isDisabled: Bool

  let action: () -> Void

  init(
    title: String,
    backgroundColor: Color? = nil,
    iconName: String? = nil,
    iconColor: Color? = nil,
    isLoading: Bool = false,
    isDisabled: Bool = false,
    action: @escaping () -> Void
  ) {
    self.title = title
    self.backgroundColor = backgroundColor
    self.iconName = iconName
    self.iconColor = iconColor
    self.isLoading = isLoading
    self.isDisabled = isDisabled
    self.action = action
  }

  private var fill: Color { backgroundColor ?? themeManager.themeColor }
  private var labelColor: Color { backgroundColor == nil ? AimPalette.onAccent : .white }

  var body: some View {
    Button(action: {
      guard !(isLoading || isDisabled) else { return }
      UIImpactFeedbackGenerator(style: .light).impactOccurred()
      action()
    }) {
      HStack(spacing: 8) {
        if isLoading {
          ProgressView()
            .progressViewStyle(CircularProgressViewStyle(tint: labelColor))
            .scaleEffect(0.8)
        } else {
          if let iconName = iconName {
            Image(systemName: iconName)
              .font(.system(size: 16, weight: .semibold))
              .foregroundStyle(iconColor ?? labelColor)
          }

          Text(title)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(labelColor)
        }
      }
      .frame(maxWidth: .infinity)
      .frame(height: 52)
      .background(fill, in: Capsule())
      .opacity((isLoading || isDisabled) ? 0.45 : 1.0)
      .contentShape(Capsule())
    }
    .buttonStyle(LauncherButtonStyle())
    .disabled(isLoading || isDisabled)
  }
}

#Preview("Action button gallery") {
  VStack(spacing: 16) {
    ActionButton(title: "Save") {}
    ActionButton(title: "Download", iconName: "arrow.down.circle") {}
    ActionButton(title: "Saving...", isLoading: true) {}
    ActionButton(title: "Delete", backgroundColor: .red, iconName: "trash") {}
    ActionButton(title: "Disabled", iconName: "lock.fill", isDisabled: true) {}
  }
  .padding()
  .aimBackground()
  .environmentObject(ThemeManager.shared)
}
