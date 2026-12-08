import SwiftUI
import UIKit

/// Secondary pill button: inkRaised fill with a hairline. Callers that pass their own
/// colors still get them.
struct RoundedButton: View {
  let text: String
  let action: () -> Void
  let backgroundColor: Color?
  let textColor: Color?
  let font: Font
  let fontWeight: Font.Weight
  let iconName: String?
  let imageName: String?

  init(
    _ text: String,
    action: @escaping () -> Void,
    backgroundColor: Color? = nil,
    textColor: Color? = nil,
    font: Font = .subheadline,
    fontWeight: Font.Weight = .medium,
    iconName: String? = nil,
    imageName: String? = nil
  ) {
    self.text = text
    self.action = action
    self.backgroundColor = backgroundColor
    self.textColor = textColor
    self.font = font
    self.fontWeight = fontWeight
    self.iconName = iconName
    self.imageName = imageName
  }

  private var resolvedText: Color { textColor ?? AimPalette.cream }
  private var resolvedFill: Color { backgroundColor ?? AimPalette.inkRaised }

  var body: some View {
    Button(action: {
      let impactFeedback = UIImpactFeedbackGenerator(style: .light)
      impactFeedback.impactOccurred()

      action()
    }) {
      HStack(spacing: 6) {
        if let iconName = iconName {
          Image(systemName: iconName)
            .font(font)
            .fontWeight(fontWeight)
        } else if imageName != nil {
          Image(systemName: aimSymbolForLegacyAsset(imageName))
            .font(font)
            .fontWeight(fontWeight)
        }

        if !text.isEmpty {
          Text(text)
            .font(font)
            .fontWeight(fontWeight)
            .lineLimit(1)
        }
      }
      .foregroundStyle(resolvedText)
      .padding(.horizontal, 14)
      .padding(.vertical, 9)
      .background(resolvedFill, in: Capsule())
      .overlay(Capsule().strokeBorder(AimPalette.hairline, lineWidth: 1))
      .contentShape(Capsule())
    }
    .buttonStyle(PlainButtonStyle())
  }
}

#Preview {
  VStack(spacing: 16) {
    RoundedButton("See All") {}
    RoundedButton("View Report", action: {}, iconName: "chart.bar")
    RoundedButton(
      "Styled Button", action: {}, backgroundColor: .orange, textColor: AimPalette.onAccent,
      iconName: "star.fill")
  }
  .padding(20)
  .aimBackground()
}
