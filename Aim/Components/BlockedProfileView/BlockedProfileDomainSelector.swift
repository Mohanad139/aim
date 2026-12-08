import SwiftUI

struct BlockedProfileDomainSelector: View {
  @EnvironmentObject var themeManager: ThemeManager

  var domains: [String]
  var buttonAction: () -> Void
  var allowMode: Bool = false
  var disabled: Bool = false
  var disabledText: String?

  private var title: String {
    return allowMode ? "Allowed" : "Blocked"
  }

  private var domainCount: Int {
    return domains.count
  }

  private var buttonText: String {
    return allowMode
      ? "Pick Allowed Domains"
      : "Pick Domains to Block"
  }

  var body: some View {
    Button(action: buttonAction) {
      HStack {
        Text(buttonText)
          .foregroundStyle(themeManager.themeColor)
        Spacer()
        Image(systemName: "chevron.right")
          .foregroundStyle(AimPalette.faint)
      }
    }
    .disabled(disabled)

    if let disabledText = disabledText, disabled {
      Text(disabledText)
        .foregroundStyle(.red)
        .padding(.top, 4)
        .font(.caption)
    } else if domainCount == 0 {
      Text("No domains chosen yet")
        .foregroundStyle(AimPalette.faint)
    } else {
      Text("Domains chosen: \(domainCount)")
        .font(.footnote)
        .foregroundStyle(AimPalette.faint)
        .padding(.top, 4)
    }
  }
}

#Preview {
  VStack(spacing: 20) {
    BlockedProfileDomainSelector(
      domains: ["example.com", "test.org"],
      buttonAction: {}
    )

    BlockedProfileDomainSelector(
      domains: [],
      buttonAction: {},
      allowMode: true
    )

    BlockedProfileDomainSelector(
      domains: ["example.com"],
      buttonAction: {},
      disabled: true,
      disabledText: "Stop the running session to change these domains"
    )
  }
  .padding()
}
