import SwiftUI

struct SoftUnblockConfigurationView: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var themeManager: ThemeManager

  let profileName: String
  let actionTitle: String
  let onStart: (SoftUnblockStrategyData) -> Void

  @State private var maximumUnblockCount: Int
  @State private var accessDurationInMinutes: Int
  @State private var allowanceResetIntervalInHours: Int?
  @State private var lastAllowanceResetIntervalInHours: Int

  init(
    profileName: String,
    initialConfiguration: SoftUnblockStrategyData,
    actionTitle: String = "Lock In",
    onStart: @escaping (SoftUnblockStrategyData) -> Void
  ) {
    self.profileName = profileName
    self.actionTitle = actionTitle
    self.onStart = onStart
    _maximumUnblockCount = State(initialValue: initialConfiguration.maximumUnblockCount)
    _accessDurationInMinutes = State(
      initialValue: initialConfiguration.accessDurationInMinutes
    )
    _allowanceResetIntervalInHours = State(
      initialValue: initialConfiguration.allowanceResetIntervalInHours
    )
    _lastAllowanceResetIntervalInHours = State(
      initialValue: initialConfiguration.allowanceResetIntervalInHours
        ?? SoftUnblockStrategyData.defaultEnabledAllowanceResetIntervalInHours
    )
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        ScrollView {
          VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 8) {
              AimGlyph(systemName: "lock.open", size: 44)
                .padding(.bottom, 4)

              Text("Brief Access")
                .font(.aimDisplay(24))
                .foregroundStyle(AimPalette.cream)

              Text("Set how often blocked apps can open, and how long each open lasts.")
                .font(.callout)
                .foregroundStyle(AimPalette.muted)
            }

            VStack(alignment: .leading, spacing: 12) {
              AimEyebrow("Open Limit")

              Text("Opening a blocked app or category uses up one open.")
                .font(.caption)
                .foregroundStyle(AimPalette.muted)

              Stepper(
                value: $maximumUnblockCount,
                in: SoftUnblockStrategyData.unblockCountRange
              ) {
                HStack(alignment: .firstTextBaseline) {
                  Text("\(maximumUnblockCount)")
                    .font(.aimDisplay(36, weight: .semibold))
                    .foregroundStyle(AimPalette.cream)
                    .contentTransition(.numericText())

                  Text(maximumUnblockCount == 1 ? "open" : "opens")
                    .foregroundStyle(AimPalette.muted)
                }
              }
              .sensoryFeedback(.selection, trigger: maximumUnblockCount)
            }
            .aimCard()

            VStack(alignment: .leading, spacing: 12) {
              AimEyebrow("Open Time")

              Text(formattedDuration)
                .font(.aimDisplay(36, weight: .semibold))
                .foregroundStyle(AimPalette.cream)
                .contentTransition(.numericText())

              Slider(
                value: durationBinding,
                in: Double(
                  SoftUnblockStrategyData.durationRange.lowerBound)...Double(
                    SoftUnblockStrategyData.durationRange.upperBound),
                step: 5
              )
              .tint(themeManager.themeColor)
              .sensoryFeedback(.selection, trigger: accessDurationInMinutes)

              HStack {
                Text("5m")
                Spacer()
                Text("1h")
              }
              .font(.caption2)
              .foregroundStyle(AimPalette.muted)
            }
            .aimCard()

            VStack(alignment: .leading, spacing: 12) {
              HStack {
                AimEyebrow("Reset Opens")

                Spacer()

                Toggle("Reset Opens", isOn: resetEnabledBinding)
                  .labelsHidden()
                  .tint(themeManager.themeColor)
              }

              Text(resetDescription)
                .font(.caption)
                .foregroundStyle(AimPalette.muted)

              if allowanceResetIntervalInHours != nil {
                Text(formattedResetInterval)
                  .font(.aimDisplay(36, weight: .semibold))
                  .foregroundStyle(AimPalette.cream)
                  .contentTransition(.numericText())

                Slider(
                  value: resetIntervalBinding,
                  in: resetIntervalRange,
                  step: 1
                )
                .tint(themeManager.themeColor)
                .sensoryFeedback(.selection, trigger: allowanceResetIntervalInHours)
                .accessibilityValue(formattedResetInterval)

                HStack {
                  Text("1h")
                  Spacer()
                  Text("24h")
                }
                .font(.caption2)
                .foregroundStyle(AimPalette.muted)
              }
            }
            .aimCard()
          }
          .padding(.horizontal, 20)
          .padding(.top, 24)
          .padding(.bottom, 16)
        }
        .scrollContentBackground(.hidden)

        startButton
          .padding(.horizontal, 24)
          .padding(.top, 12)
          .padding(.bottom, 16)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .aimBackground()
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(action: { dismiss() }) {
            Image(systemName: "xmark")
              .foregroundStyle(AimPalette.cream)
          }
          .accessibilityLabel("Cancel")
        }
      }
    }
  }

  private var startButton: some View {
    SessionPrimaryButton(title: actionTitle, systemImage: "checkmark") {
      onStart(
        SoftUnblockStrategyData(
          accessDurationInMinutes: accessDurationInMinutes,
          maximumUnblockCount: maximumUnblockCount,
          allowanceResetIntervalInHours: allowanceResetIntervalInHours
        )
      )
      dismiss()
    }
  }

  private var durationBinding: Binding<Double> {
    Binding(
      get: { Double(accessDurationInMinutes) },
      set: { accessDurationInMinutes = Int($0) }
    )
  }

  private var resetEnabledBinding: Binding<Bool> {
    Binding(
      get: { allowanceResetIntervalInHours != nil },
      set: { isEnabled in
        allowanceResetIntervalInHours = isEnabled ? lastAllowanceResetIntervalInHours : nil
      }
    )
  }

  private var resetIntervalBinding: Binding<Double> {
    Binding(
      get: { Double(allowanceResetIntervalInHours ?? lastAllowanceResetIntervalInHours) },
      set: { value in
        let interval = Int(value)
        allowanceResetIntervalInHours = interval
        lastAllowanceResetIntervalInHours = interval
      }
    )
  }

  private var resetIntervalRange: ClosedRange<Double> {
    let range = SoftUnblockStrategyData.allowanceResetIntervalRangeInHours
    return Double(range.lowerBound)...Double(range.upperBound)
  }

  private var formattedDuration: String {
    accessDurationInMinutes == 60 ? "1 hour" : "\(accessDurationInMinutes) minutes"
  }

  private var formattedResetInterval: String {
    let interval = allowanceResetIntervalInHours ?? lastAllowanceResetIntervalInHours
    return interval == 1 ? "1 hour" : "\(interval) hours"
  }

  private var resetDescription: String {
    guard let allowanceResetIntervalInHours else {
      return "Opens don't refill during this session."
    }

    if allowanceResetIntervalInHours == 1 {
      return "Your opens refill every hour."
    }

    return "Your opens refill every \(allowanceResetIntervalInHours) hours."
  }
}

#Preview {
  SoftUnblockConfigurationView(
    profileName: "Deep Work",
    initialConfiguration: SoftUnblockStrategyData(
      accessDurationInMinutes: 15,
      maximumUnblockCount: 3,
      allowanceResetIntervalInHours: 6
    ),
    onStart: { _ in }
  )
  .environmentObject(ThemeManager.shared)
}
