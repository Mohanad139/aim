import SwiftUI

struct CustomToggle: View {
  @EnvironmentObject var themeManager: ThemeManager

  let title: String
  let description: String
  @Binding var isOn: Bool
  var isDisabled: Bool = false
  var errorMessage: String? = nil
  var learnMoreURL: URL? = nil

  private var attributedDescription: AttributedString {
    var attributedDescription = AttributedString(description)

    guard let learnMoreURL else {
      return attributedDescription
    }

    attributedDescription.append(AttributedString(" "))

    var learnMore = AttributedString("Learn more")
    learnMore.link = learnMoreURL
    learnMore.foregroundColor = themeManager.themeColor
    attributedDescription.append(learnMore)

    return attributedDescription
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Toggle(title, isOn: $isOn)
        .foregroundStyle(AimPalette.cream)
        .disabled(isDisabled)
        .tint(themeManager.themeColor)

      Text(attributedDescription)
        .font(.caption)
        .foregroundStyle(AimPalette.muted)
        .padding(.vertical, 4)
        .fixedSize(horizontal: false, vertical: true)
        .lineLimit(nil)
        .padding(.trailing, 80)

      if isDisabled && errorMessage != nil {
        Text(errorMessage!)
          .font(.caption)
          .foregroundColor(.red)
      }
    }
  }
}

#Preview {
  VStack(alignment: .leading, spacing: 16) {
    CustomToggle(
      title: "Turn On Feature",
      description: "A short note on what this switch controls.",
      isOn: .constant(true)
    )

    CustomToggle(
      title: "Turn On Feature",
      description:
        "A switch with a much longer note, so you can see how the layout holds up when the text wraps",
      isOn: .constant(false)
    )

    CustomToggle(
      title: "Unavailable Switch",
      description: "You can't change this one right now.",
      isOn: .constant(false),
      isDisabled: true
    )
  }
  .padding()
  .aimBackground()
  .environmentObject(ThemeManager.shared)
}
