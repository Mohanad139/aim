import FamilyControls
import SwiftUI
import UserNotifications

private struct ProfileFieldDivider: View {
  var isVisible: Bool

  var body: some View {
    if isVisible {
      Rectangle()
        .fill(AimPalette.hairline)
        .frame(height: 1)
    }
  }
}

struct BlockedProfileNameFields: View {
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool
  var showsFieldLabels: Bool = true

  var body: some View {
    TextField(
      showsFieldLabels ? "Name" : "",
      text: $draft.name,
      prompt: Text("Name")
    )
    .textContentType(.none)
    .disabled(disabled)
  }
}

struct BlockedProfileNameSection: View {
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool

  var body: some View {
    Section("Name") {
      BlockedProfileNameFields(draft: draft, disabled: disabled)
    }
  }
}

struct BlockedProfileStrategyFields: View {
  @EnvironmentObject private var themeManager: ThemeManager

  @ObservedObject var draft: BlockedProfileDraft
  @Binding var showingStrategyPicker: Bool
  var disabled: Bool
  var showsSeparators: Bool = false

  var body: some View {
    Button(action: { showingStrategyPicker = true }) {
      HStack {
        Text("Pick a Strategy")
          .foregroundStyle(themeManager.themeColor)
        Spacer()
        Image(systemName: "chevron.right")
          .foregroundStyle(AimPalette.faint)
      }
    }
    .disabled(disabled)

    if let selectedStrategy = draft.selectedStrategy {
      ProfileFieldDivider(isVisible: showsSeparators)

      StrategyRow(
        strategy: selectedStrategy,
        isSelected: false,
        onTap: {},
        accessoryStyle: .none
      )
      .allowsHitTesting(false)
    }
  }
}

struct BlockedProfileStrategySection: View {
  @EnvironmentObject private var themeManager: ThemeManager

  @ObservedObject var draft: BlockedProfileDraft
  @Binding var showingStrategyPicker: Bool
  var disabled: Bool
  var showsStartSettings: Bool = false
  var onUpdateStartSettings: ((StrategyStartSettingsKind) -> Void)?

  var body: some View {
    Section {
      BlockedProfileStrategyFields(
        draft: draft,
        showingStrategyPicker: $showingStrategyPicker,
        disabled: disabled
      )

      if showsStartSettings,
        let settingsKind = StrategyStartSettingsKind(strategy: draft.selectedStrategy)
      {
        Button {
          onUpdateStartSettings?(settingsKind)
        } label: {
          HStack {
            Text("Edit How It Starts")
              .foregroundStyle(themeManager.themeColor)
            Spacer()
            Image(systemName: "chevron.right")
              .foregroundStyle(AimPalette.muted)
          }
        }
        .disabled(disabled)

        CustomToggle(
          title: "Ask Before Each Start",
          description: "When off, your saved settings are used right away.",
          isOn: $draft.askForStartSettings,
          isDisabled: disabled
        )
      }
    } header: {
      Text("Your Strategy")
    }
  }
}

struct BlockedProfileAppsFields: View {
  @ObservedObject var draft: BlockedProfileDraft
  @Binding var showingActivityPicker: Bool
  var disabled: Bool
  var showsSeparators: Bool = false

  var body: some View {
    BlockedProfileAppSelector(
      selection: draft.selectedActivity,
      buttonAction: { showingActivityPicker = true },
      allowMode: draft.enableAllowMode,
      disabled: disabled
    )

    ProfileFieldDivider(isVisible: showsSeparators)

    CustomToggle(
      title: "Allow Just These Apps",
      description:
        "During sessions, only the apps you pick stay open. Turning this on clears the apps you chose to block.",
      isOn: $draft.enableAllowMode,
      isDisabled: disabled || !draft.selectedStrategySupportsAllowMode,
      errorMessage: draft.selectedStrategySupportsAllowMode
        ? nil : "Allow-only can't be used with Temporary Access."
    )

    ProfileFieldDivider(isVisible: showsSeparators)

    CustomToggle(
      title: "Also Block Sites in Safari",
      description:
        "Blocks the chosen websites in Safari too. When off, Safari is left open.",
      isOn: $draft.enableSafariBlocking,
      isDisabled: disabled
    )
    .onChange(of: draft.enableAllowMode) { _, newValue in
      draft.selectedActivity = FamilyActivitySelection(includeEntireCategory: newValue)
    }
  }
}

struct BlockedProfileAppsSection: View {
  @ObservedObject var draft: BlockedProfileDraft
  @Binding var showingActivityPicker: Bool
  var disabled: Bool

  var body: some View {
    Section((draft.enableAllowMode ? "Allowed" : "Blocked") + " Apps") {
      BlockedProfileAppsFields(
        draft: draft,
        showingActivityPicker: $showingActivityPicker,
        disabled: disabled
      )
    }
  }
}

struct BlockedProfileDomainsFields: View {
  @ObservedObject var draft: BlockedProfileDraft
  @Binding var showingDomainPicker: Bool
  var disabled: Bool
  var showsSeparators: Bool = false

  var body: some View {
    BlockedProfileDomainSelector(
      domains: draft.domains,
      buttonAction: { showingDomainPicker = true },
      allowMode: draft.enableAllowModeDomain,
      disabled: disabled
    )

    ProfileFieldDivider(isVisible: showsSeparators)


    CustomToggle(
      title: "Allow Just These Domains",
      description:
        "During sessions, only the domains you pick stay reachable.",
      isOn: $draft.enableAllowModeDomain,
      isDisabled: disabled || draft.enableMacSync,
      errorMessage: draft.enableMacSync ? "Allow-only can't be used on Mac." : nil
    )

    ProfileFieldDivider(isVisible: showsSeparators)

    CustomToggle(
      title: "Filter Adult Sites",
      description:
        "Turns on Apple's adult-content filter during sessions. You can add more domains to block too.",
      isOn: $draft.enableAdultContentBlocking,
      isDisabled: disabled || draft.enableMacSync,
      errorMessage: draft.enableMacSync ? "Adult site filtering can't be used on Mac." : nil
    )
    .onChange(of: draft.enableAllowModeDomain) { _, newValue in
      if newValue {
        draft.enableAdultContentBlocking = false
      }
    }
    .onChange(of: draft.enableAdultContentBlocking) { _, newValue in
      if newValue {
        draft.enableAllowModeDomain = false
      }
    }
  }
}

struct BlockedProfileDomainsSection: View {
  @ObservedObject var draft: BlockedProfileDraft
  @Binding var showingDomainPicker: Bool
  var disabled: Bool

  var body: some View {
    Section((draft.enableAllowModeDomain ? "Allowed" : "Blocked") + " Domains") {
      BlockedProfileDomainsFields(
        draft: draft,
        showingDomainPicker: $showingDomainPicker,
        disabled: disabled
      )
    }
  }
}

struct BlockedProfileStrictUnlocksFields: View {
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool

  var body: some View {
    BlockedProfilePhysicalUnblockSelector(
      physicalUnblockItems: $draft.physicalUnblockItems,
      disabled: disabled
    )
  }
}

struct BlockedProfileStrictUnlocksSection: View {
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool

  var body: some View {
    Section("Tags and Codes") {
      BlockedProfileStrictUnlocksFields(draft: draft, disabled: disabled)
    }
  }
}

struct BlockedProfileScheduleFields: View {
  @ObservedObject var draft: BlockedProfileDraft
  @Binding var showingSchedulePicker: Bool
  var disabled: Bool

  var body: some View {
    BlockedProfileScheduleSelector(
      schedule: draft.schedule,
      buttonAction: { showingSchedulePicker = true },
      disabled: disabled
    )
  }
}

struct BlockedProfileScheduleSection: View {
  @ObservedObject var draft: BlockedProfileDraft
  @Binding var showingSchedulePicker: Bool
  var disabled: Bool

  var body: some View {
    Section("Schedule") {
      BlockedProfileScheduleFields(
        draft: draft,
        showingSchedulePicker: $showingSchedulePicker,
        disabled: disabled
      )
    }
  }
}

struct BlockedProfileBreaksFields: View {
  @EnvironmentObject private var themeManager: ThemeManager

  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool
  var showsSeparators: Bool = false

  private let minimumBreakDurationInMinutes = 5
  private let maximumBreakDurationInMinutes = 60

  @ViewBuilder
  var body: some View {
    if draft.selectedStrategyAllowsTimedBreaks {
      CustomToggle(
        title: "Let Me Take Breaks",
        description:
          "Step away mid-session. Each break ends on its own after the time you pick.",
        isOn: $draft.enableBreaks,
        isDisabled: disabled
      )

      if draft.enableBreaks {
        ProfileFieldDivider(isVisible: showsSeparators)

        breakDurationPicker

        ProfileFieldDivider(isVisible: showsSeparators)

        CustomToggle(
          title: "More Than One Break",
          description: "Split your break time across several breaks until it runs out.",
          isOn: $draft.allowMultipleBreaks,
          isDisabled: disabled
        )
      }
    } else {
      ProfileFieldNotice(
        title: "No breaks with Temporary Access",
        message:
          "This strategy already lets you open blocked apps and categories briefly, so this profile doesn't need timed breaks."
      )
    }
  }

  private var breakDurationPicker: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text("Break Length")

        Spacer()

        Text(DateFormatters.formatMinutes(draft.breakTimeInMinutes))
          .fontWeight(.semibold)
          .foregroundStyle(AimPalette.muted)
          .contentTransition(.numericText())
      }

      Slider(
        value: breakDurationBinding,
        in: Double(minimumBreakDurationInMinutes)...Double(maximumBreakDurationInMinutes),
        step: 5
      )
      .tint(themeManager.themeColor)
      .accessibilityValue(DateFormatters.formatMinutes(draft.breakTimeInMinutes))

      HStack {
        Text("5m")
        Spacer()
        Text("1h")
      }
      .font(.caption2)
      .foregroundStyle(AimPalette.muted)
    }
    .disabled(disabled)
  }

  private var breakDurationBinding: Binding<Double> {
    Binding(
      get: { Double(draft.breakTimeInMinutes) },
      set: { draft.breakTimeInMinutes = Int($0) }
    )
  }
}

struct BlockedProfileBreaksSection: View {
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool

  var body: some View {
    Section("Breaks") {
      BlockedProfileBreaksFields(draft: draft, disabled: disabled)
    }
  }
}

private struct ProfileFieldNotice: View {
  let title: String
  let message: String

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(title)
        .font(.subheadline)
        .fontWeight(.semibold)
        .foregroundStyle(AimPalette.cream)

      Text(message)
        .font(.caption)
        .foregroundStyle(AimPalette.muted)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.vertical, 4)
  }
}

struct BlockedProfileStrictSafeguardsFields: View {
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool
  var showsSeparators: Bool = false

  var body: some View {
    CustomToggle(
      title: "Block Deleting Apps",
      description:
        "Stop apps from being deleted during sessions, including Aim.",
      isOn: $draft.enableStrictMode,
      isDisabled: disabled
    )

    ProfileFieldDivider(isVisible: showsSeparators)

    CustomToggle(
      title: "Block Installing Apps",
      description:
        "No new apps can be installed while a session runs.",
      isOn: $draft.enableBlockAppInstallation,
      isDisabled: disabled
    )
  }
}

struct BlockedProfileSessionSafeguardsFields: View {
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool
  var showsSeparators: Bool = false

  @State private var showingEmergencyUnblockWarning = false

  var body: some View {
    BlockedProfileHardModeFields(draft: draft, disabled: disabled)

    ProfileFieldDivider(isVisible: showsSeparators)

    CustomToggle(
      title: "Require Aim to Stop",
      description:
        "Only the app can stop this profile. Control Center, Shortcuts, and NFC or QR links won't end it.",
      isOn: $draft.disableBackgroundStops,
      isDisabled: disabled
    )

    ProfileFieldDivider(isVisible: showsSeparators)

    CustomToggle(
      title: "Allow Emergency Unblocks",
      description:
        "A few chances to end a running session early when you really need to.",
      isOn: emergencyUnblockBinding,
      isDisabled: disabled
    )
    .alert("Risk of Getting Stuck", isPresented: $showingEmergencyUnblockWarning) {
      Button("Cancel", role: .cancel) {}
      Button("Turn Off Anyway", role: .destructive) {
        draft.enableEmergencyUnblock = false
      }
    } message: {
      Text(
        "Without emergency unblock, you have no backup way to end a running session. "
          + "If the NFC tag, QR code, or barcode you need is lost, broken, or out of reach, "
          + "you might not be able to stop the session, and apps and features on this "
          + "phone could stay blocked."
      )
    }
  }

  private var emergencyUnblockBinding: Binding<Bool> {
    Binding(
      get: { draft.enableEmergencyUnblock },
      set: { newValue in
        guard !newValue, draft.enableEmergencyUnblock else {
          draft.enableEmergencyUnblock = newValue
          return
        }

        showingEmergencyUnblockWarning = true
      }
    )
  }
}

struct BlockedProfileStrictSafeguardsSection: View {
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool

  var body: some View {
    Section("Guard the Session") {
      BlockedProfileStrictSafeguardsFields(draft: draft, disabled: disabled)
    }
  }
}

struct BlockedProfileSessionSafeguardsSection: View {
  @ObservedObject var draft: BlockedProfileDraft
  var disabled: Bool

  var body: some View {
    Section("How to Stop") {
      BlockedProfileSessionSafeguardsFields(draft: draft, disabled: disabled)
    }
  }
}

struct BlockedProfileNotificationsFields: View {
  @EnvironmentObject private var strategyManager: StrategyManager
  @EnvironmentObject private var themeManager: ThemeManager
  @FocusState private var isReminderTimeFocused: Bool
  @State private var hasNotificationPermission = true

  @ObservedObject var draft: BlockedProfileDraft
  var profile: BlockedProfiles?
  var disabled: Bool
  var showsSeparators: Bool = false

  var body: some View {
    notificationFields
  }

  @ViewBuilder
  private var notificationFields: some View {
    CustomToggle(
      title: "Show Live Activity",
      description:
        "See how far along your session is from the Lock Screen.",
      isOn: $draft.enableLiveActivity,
      isDisabled: disabled
    )

    ProfileFieldDivider(isVisible: showsSeparators)

    CustomToggle(
      title: "Heads-up before blocking",
      description:
        "A nudge 15 minutes before a schedule starts, or 1 to 5 minutes before a break, pause, or Temporary Access ends.",
      isOn: $draft.enableBlockingWarnings,
      isDisabled: disabled
    )
    .task(id: draft.enableBlockingWarnings) {
      guard draft.enableBlockingWarnings else { return }
      hasNotificationPermission =
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [
          .alert, .sound,
        ])) == true
    }

    if draft.enableBlockingWarnings && !hasNotificationPermission {
      Text("Turn on notifications in Settings to get these heads-ups.")
        .font(.caption)
        .foregroundStyle(AimPalette.muted)
    }

    ProfileFieldDivider(isVisible: showsSeparators)

    CustomToggle(
      title: "Reminder",
      description:
        "Get nudged to start this profile again once it ends.",
      isOn: $draft.enableReminder,
      isDisabled: disabled
    )

    if draft.enableReminder {
      ProfileFieldDivider(isVisible: showsSeparators)

      HStack {
        Text("Remind me after")
        Spacer()
        TextField(
          "",
          value: $draft.reminderTimeInMinutes,
          format: .number
        )
        .keyboardType(.numberPad)
        .multilineTextAlignment(.center)
        .frame(width: 58)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(AimPalette.inkHigh)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
          RoundedRectangle(cornerRadius: 8, style: .continuous)
            .stroke(
              isReminderTimeFocused
                ? themeManager.themeColor : AimPalette.hairline,
              lineWidth: isReminderTimeFocused ? 2 : 1
            )
        }
        .focused($isReminderTimeFocused)
        .disabled(disabled)
        .font(.subheadline)
        .foregroundStyle(disabled ? AimPalette.faint : AimPalette.cream)
        .accessibilityLabel("Minutes until the reminder")

        Text("minutes")
          .font(.subheadline)
          .foregroundStyle(AimPalette.muted)
      }
      .listRowSeparator(.visible)

      ProfileFieldDivider(isVisible: showsSeparators)

      VStack(alignment: .leading) {
        Text("Message to show")
        TextField(
          "Message to show",
          text: $draft.customReminderMessage,
          prompt: Text(strategyManager.defaultReminderMessage(forProfile: profile)),
          axis: .vertical
        )
        .foregroundStyle(AimPalette.muted)
        .lineLimit(...3)
        .onChange(of: draft.customReminderMessage) { _, newValue in
          if newValue.count > 178 {
            draft.customReminderMessage = String(newValue.prefix(178))
          }
        }
        .disabled(disabled)
      }
    }

    if !disabled {
      Button {
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url)
        }
      } label: {
        Text("Open notification settings")
          .foregroundStyle(themeManager.themeColor)
          .font(.caption)
      }
    }
  }
}

struct BlockedProfileNotificationsSection: View {
  @ObservedObject var draft: BlockedProfileDraft
  var profile: BlockedProfiles?
  var disabled: Bool

  var body: some View {
    Section("Notifications") {
      BlockedProfileNotificationsFields(
        draft: draft,
        profile: profile,
        disabled: disabled
      )
    }
  }
}
