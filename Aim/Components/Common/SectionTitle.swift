import SwiftUI

struct SectionTitle: View {
  let title: String
  let buttonText: String?
  let buttonAction: (() -> Void)?
  let buttonIcon: String?

  init(
    _ title: String, buttonText: String? = nil, buttonAction: (() -> Void)? = nil,
    buttonIcon: String? = nil
  ) {
    self.title = title
    self.buttonText = buttonText
    self.buttonAction = buttonAction
    self.buttonIcon = buttonIcon
  }

  var body: some View {
    HStack {
      AimEyebrow(title)

      Spacer()

      if let buttonText = buttonText, let buttonAction = buttonAction {
        RoundedButton(buttonText, action: buttonAction, iconName: buttonIcon)
      }
    }
    .padding(.bottom, 10)
  }
}

// Preview
#Preview {
  VStack(spacing: 24) {
    SectionTitle("Lately")

    SectionTitle(
      "Your Sessions",
      buttonText: "See All",
      buttonAction: { print("See All tapped") })

    SectionTitle(
      "This Week",
      buttonText: "View Report",
      buttonAction: { print("View Report tapped") })

    SectionTitle(
      "Achievements",
      buttonText: "Manage",
      buttonAction: { print("Manage tapped") })

    SectionTitle(
      "App Usage",
      buttonText: "Settings",
      buttonAction: { print("Settings tapped") })
  }
  .padding(20)
}
