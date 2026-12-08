import SwiftUI

struct BlockedProfileHardModeFields: View {
  @EnvironmentObject private var themeManager: ThemeManager
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool

  var body: some View {
    CustomToggle(
      title: "Hard Mode",
      description: draft.selectedStrategyAllowsHardMode
        ? "The Stop button stays hidden for the time you pick."
        : "Timers can't use this. Hide the Stop button another way.",
      isOn: $draft.enableHardMode,
      isDisabled: disabled || !draft.selectedStrategyAllowsHardMode
    )

    if draft.enableHardMode && draft.selectedStrategyAllowsHardMode {
      VStack(alignment: .leading, spacing: 10) {
        HStack {
          Text("Locked For")
          Spacer()
          Text(DateFormatters.formatMinutes(draft.hardModeDurationInMinutes))
            .fontWeight(.semibold)
            .foregroundStyle(AimPalette.muted)
            .contentTransition(.numericText())
        }

        Slider(
          value: Binding(
            get: { Double(draft.hardModeDurationInMinutes) },
            set: { draft.hardModeDurationInMinutes = Int($0) }
          ),
          in: 30...720,
          step: 30
        )
        .tint(themeManager.themeColor)
        .accessibilityLabel("How long Hard Mode stays locked")
        .accessibilityValue(DateFormatters.formatMinutes(draft.hardModeDurationInMinutes))

        HStack {
          Text("30m")
          Spacer()
          Text("12h")
        }
        .font(.caption2)
        .foregroundStyle(AimPalette.muted)
      }
      .disabled(disabled)
    }
  }
}

#Preview {
  Form {
    BlockedProfileHardModeFields(
      draft: BlockedProfileDraft(
        profile: BlockedProfiles(name: "Work", enableHardMode: true, hardModeDurationInMinutes: 90)
      ),
      disabled: false
    )
  }
  .environmentObject(ThemeManager())
}
