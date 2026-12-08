import FamilyControls
import SwiftUI

struct BlockedProfileAppSelector: View {
  @EnvironmentObject var themeManager: ThemeManager

  var selection: FamilyActivitySelection
  var buttonAction: () -> Void
  var allowMode: Bool = false
  var disabled: Bool = false
  var disabledText: String?

  private var title: String {
    return allowMode ? "Allowed" : "Blocked"
  }

  private var catAndAppCount: Int {
    return FamilyActivityUtil.countSelectedActivities(selection, allowMode: allowMode)
  }

  private var countDisplayText: String {
    return FamilyActivityUtil.getCountDisplayText(selection, allowMode: allowMode)
  }

  private var shouldShowWarning: Bool {
    return FamilyActivityUtil.shouldShowAllowModeWarning(selection, allowMode: allowMode)
  }

  private var buttonText: String {
    return allowMode
      ? "Pick Allowed Apps"
      : "Pick Apps to Block"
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
    } else if catAndAppCount == 0 {
      Text("No apps chosen yet")
        .foregroundStyle(AimPalette.faint)
    } else {
      VStack(alignment: .leading, spacing: 4) {
        Text("\(countDisplayText) chosen")
          .font(.footnote)
          .foregroundStyle(AimPalette.faint)

        if shouldShowWarning {
          Text("A category counts as every app inside it. Apple caps this at 50.")
            .font(.caption)
            .foregroundStyle(themeManager.themeColor)
            .padding(.top, 4)
        }
      }
      .padding(.top, 4)
    }

  }
}

#Preview {
  BlockedProfileAppSelector(
    selection: FamilyActivitySelection(),
    buttonAction: {},
    disabled: true,
    disabledText: "Stop the running session to change these apps"
  )

  BlockedProfileAppSelector(
    selection: FamilyActivitySelection(),
    buttonAction: {},
    allowMode: true,
    disabled: true,
    disabledText: "Stop the running session to change these apps"
  )
}
