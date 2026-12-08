import FamilyControls
import SwiftData
import SwiftUI

private enum GuidedProfileStep: Int, CaseIterable, Identifiable {
  case name
  case strategy
  case apps
  case domains
  case strictUnlocks
  case schedule
  case breaks
  case strictSafeguards
  case sessionSafeguards
  case notifications
  case review

  var id: Int { rawValue }

  var title: String {
    switch self {
    case .name:
      return "Name"
    case .strategy:
      return "Method"
    case .apps:
      return "Apps"
    case .domains:
      return "Websites"
    case .strictUnlocks:
      return "Unlocks"
    case .schedule:
      return "Schedule"
    case .breaks:
      return "Breaks"
    case .strictSafeguards:
      return "Protection"
    case .sessionSafeguards:
      return "Session"
    case .notifications:
      return "Notifications"
    case .review:
      return "Review"
    }
  }

  var introTitle: String {
    switch self {
    case .name:
      return "Give it a name"
    case .strategy:
      return "Pick how you lock in and let go"
    case .apps:
      return "Pick the apps that count"
    case .domains:
      return "Pick the websites that count"
    case .strictUnlocks:
      return "Pick unlock tags or codes"
    case .schedule:
      return "Run it on a schedule"
    case .breaks:
      return "Plan your breaks"
    case .strictSafeguards:
      return "Make it harder to quit"
    case .sessionSafeguards:
      return "Decide how sessions end"
    case .notifications:
      return "Pick your alerts"
    case .review:
      return "Check it over"
    }
  }

  var introDescription: String {
    switch self {
    case .name:
      return "A profile holds the apps, websites, schedules, and rules you aim to keep in one place."
    case .strategy:
      return
        "Pick the method that suits this profile. "
        + "Starting and stopping can each work a different way."
    case .apps:
      return "Pick the apps or categories this profile blocks or lets through."
    case .domains:
      return
        "Add specific domains, choose how they're blocked in Safari."
    case .strictUnlocks:
      return
        "With some methods, any NFC tag, QR code, or barcode can end a session. "
        + "Add a specific tag or code here to require that one. Add as many as you like."
    case .schedule:
      return "A schedule starts this profile for you on the days you pick."
    case .breaks:
      return "A timed break pauses blocking once in a session, then picks back up."
    case .strictSafeguards:
      return
        "These options stop you from slipping past blocks "
        + "by removing or adding apps."
    case .sessionSafeguards:
      return
        "Decide how a running session can end and whether emergency unblocks are on."
    case .notifications:
      return "Live Activities and reminders keep your session in view."
    case .review:
      return "Save the profile now, or step back to change anything."
    }
  }
}

struct GuidedBlockedProfileCreationView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var themeManager: ThemeManager

  let onBackFromFirst: (() -> Void)?

  @StateObject private var draft = BlockedProfileDraft()

  @State private var currentStep: GuidedProfileStep = .name
  @State private var showingActivityPicker = false
  @State private var showingDomainPicker = false
  @State private var showingSchedulePicker = false
  @State private var showingStrategyPicker = false
  @State private var alertIdentifier: AlertIdentifier?
  @State private var navigationDirection: CGFloat = 1

  private let steps = GuidedProfileStep.allCases

  private var currentStepIndex: Int {
    return steps.firstIndex(of: currentStep) ?? 0
  }

  private var isFirstStep: Bool {
    return currentStepIndex == 0
  }

  private var isLastStep: Bool {
    return currentStepIndex == steps.count - 1
  }

  private var canContinue: Bool {
    return currentStep != .name || draft.isValid
  }

  private var stepAnimation: Animation {
    .spring(response: 0.28, dampingFraction: 0.84, blendDuration: 0.04)
  }

  private var stepTransition: AnyTransition {
    let insertionEdge: Edge = navigationDirection > 0 ? .bottom : .top
    let removalEdge: Edge = navigationDirection > 0 ? .top : .bottom

    return .asymmetric(
      insertion: .move(edge: insertionEdge)
        .combined(with: .opacity)
        .combined(with: .scale(scale: 0.985, anchor: .top)),
      removal: .move(edge: removalEdge)
        .combined(with: .opacity)
    )
  }

  init(onBackFromFirst: (() -> Void)? = nil) {
    self.onBackFromFirst = onBackFromFirst
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        ScrollView {
          VStack(alignment: .leading, spacing: 0) {
            stepIntroHeader
              .id("header-\(currentStep.id)")
              .transition(stepTransition)

            stepContent
              .id("content-\(currentStep.id)")
              .transition(stepTransition)
          }
        }
        .scrollDismissesKeyboard(.interactively)
        .animation(stepAnimation, value: currentStep)
        .frame(maxWidth: .infinity)
        .aimBackground()

        stepControls
      }
      .aimBackground()
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(action: handleBackAction) {
            Label("Back", systemImage: "chevron.left")
          }
        }

        ToolbarItem(placement: .topBarTrailing) {
          Button(action: { dismiss() }) {
            Image(systemName: "xmark")
          }
          .accessibilityLabel("Cancel")
        }
      }
      .sheet(isPresented: $showingActivityPicker) {
        AppPicker(
          selection: $draft.selectedActivity,
          isPresented: $showingActivityPicker,
          allowMode: draft.enableAllowMode
        )
      }
      .sheet(isPresented: $showingDomainPicker) {
        DomainPicker(
          domains: $draft.domains,
          isPresented: $showingDomainPicker,
          allowMode: draft.enableAllowModeDomain
        )
      }
      .sheet(isPresented: $showingSchedulePicker) {
        SchedulePicker(
          schedule: $draft.schedule,
          isPresented: $showingSchedulePicker
        )
      }
      .sheet(isPresented: $showingStrategyPicker) {
        StrategyPicker(
          strategies: StrategyManager.availableStrategies,
          selectedStrategy: $draft.selectedStrategy,
          isPresented: $showingStrategyPicker
        )
      }
      .alert(item: $alertIdentifier) { alert in
        Alert(
          title: Text("Error"),
          message: Text(alert.errorMessage ?? "Something went wrong."),
          dismissButton: .default(Text("OK"))
        )
      }
    }
  }

  private var stepIntroHeader: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 10) {
        ReticleMark(
          color: themeManager.themeColor,
          fill: Double(currentStepIndex + 1) / Double(steps.count)
        )
        .frame(width: 18, height: 18)
        .animation(stepAnimation, value: currentStepIndex)
        .accessibilityHidden(true)

        Text("\(currentStepIndex + 1) of \(steps.count)")
          .font(.aimEyebrow)
          .tracking(1.2)
          .foregroundStyle(AimPalette.muted)
          .monospacedDigit()
      }
      .padding(.leading, 1)
        .contentTransition(.numericText())
        .animation(.easeInOut(duration: 0.16), value: currentStepIndex)

      Text(currentStepIntroTitle)
        .font(.aimDisplay(30))
        .foregroundStyle(AimPalette.cream)
        .contentTransition(.interpolate)

      Text(currentStepIntroDescription)
        .font(.body)
        .foregroundStyle(AimPalette.muted)
        .lineSpacing(3)
        .contentTransition(.interpolate)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, 20)
    .padding(.top, 20)
    .padding(.bottom, 28)
  }

  private var currentStepIntroTitle: String {
    if currentStep == .breaks && !draft.selectedStrategyAllowsTimedBreaks {
      return "No breaks needed"
    }

    return currentStep.introTitle
  }

  private var currentStepIntroDescription: String {
    if currentStep == .breaks && !draft.selectedStrategyAllowsTimedBreaks {
      return
        "Temporary Access already lets you open blocked apps and categories briefly, so you can skip timed breaks."
    }

    return currentStep.introDescription
  }

  @ViewBuilder
  private var stepContent: some View {
    switch currentStep {
    case .name:
      guidedCard(title: "Name") {
        BlockedProfileNameFields(
          draft: draft,
          disabled: false,
          showsFieldLabels: false
        )
      }

    case .strategy:
      guidedCard(title: "Lock-In Method") {
        BlockedProfileStrategyFields(
          draft: draft,
          showingStrategyPicker: $showingStrategyPicker,
          disabled: false,
          showsSeparators: true
        )
      }

    case .apps:
      guidedCard(title: (draft.enableAllowMode ? "Allowed" : "Blocked") + " Apps") {
        BlockedProfileAppsFields(
          draft: draft,
          showingActivityPicker: $showingActivityPicker,
          disabled: false,
          showsSeparators: true
        )
      }

    case .domains:
      guidedCard(title: (draft.enableAllowModeDomain ? "Allowed" : "Blocked") + " Domains") {
        BlockedProfileDomainsFields(
          draft: draft,
          showingDomainPicker: $showingDomainPicker,
          disabled: false,
          showsSeparators: true
        )
      }

    case .strictUnlocks:
      guidedCard(title: "Unlock Tags and Codes") {
        BlockedProfileStrictUnlocksFields(draft: draft, disabled: false)
      }

    case .schedule:
      guidedCard(title: "Schedule") {
        BlockedProfileScheduleFields(
          draft: draft,
          showingSchedulePicker: $showingSchedulePicker,
          disabled: false
        )
      }

    case .breaks:
      guidedCard(title: "Breaks") {
        BlockedProfileBreaksFields(
          draft: draft,
          disabled: false,
          showsSeparators: true
        )
      }

    case .strictSafeguards:
      guidedCard(title: "Quit Protection") {
        BlockedProfileStrictSafeguardsFields(
          draft: draft,
          disabled: false,
          showsSeparators: true
        )
      }

    case .sessionSafeguards:
      guidedCard(title: "Ending a Session") {
        BlockedProfileSessionSafeguardsFields(
          draft: draft,
          disabled: false,
          showsSeparators: true
        )
      }

    case .notifications:
      guidedCard(title: "Notifications") {
        BlockedProfileNotificationsFields(
          draft: draft,
          profile: nil,
          disabled: false,
          showsSeparators: true
        )
      }

    case .review:
      guidedCard(title: "Summary") {
        GuidedProfileReviewContent(draft: draft)
      }
    }
  }

  private func guidedCard<Content: View>(
    title: String,
    @ViewBuilder content: () -> Content
  ) -> some View {
    VStack(alignment: .leading, spacing: 14) {
      VStack(alignment: .leading, spacing: 16) {
        content()
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, 4)
      .padding(.vertical, 2)
      .aimCard(padding: 16)
    }
    .padding(.horizontal, 20)
    .padding(.bottom, 28)
  }

  private var stepControls: some View {
    ActionButton(
      title: isLastStep ? "Save Profile" : "Next",
      backgroundColor: themeManager.themeColor,
      isDisabled: !canContinue
    ) {
      handlePrimaryAction()
    }
    .padding(.horizontal, 20)
    .padding(.top, 12)
    .padding(.bottom, 16)
  }

  private func handlePrimaryAction() {
    if isLastStep {
      createProfile()
    } else {
      goNext()
    }
  }

  private func goNext() {
    guard currentStepIndex < steps.count - 1 else { return }
    navigationDirection = 1
    withAnimation(stepAnimation) {
      currentStep = steps[currentStepIndex + 1]
    }
  }

  private func goBack() {
    guard currentStepIndex > 0 else { return }
    navigationDirection = -1
    withAnimation(stepAnimation) {
      currentStep = steps[currentStepIndex - 1]
    }
  }

  private func handleBackAction() {
    if isFirstStep {
      onBackFromFirst?() ?? dismiss()
    } else {
      goBack()
    }
  }

  private func createProfile() {
    do {
      _ = try draft.save(existingProfile: nil, in: modelContext)
      dismiss()
    } catch {
      alertIdentifier = AlertIdentifier(id: .error, errorMessage: error.localizedDescription)
    }
  }
}

private struct GuidedProfileReviewContent: View {
  @ObservedObject var draft: BlockedProfileDraft

  var body: some View {
    VStack(spacing: 0) {
      reviewRow(title: "Name", value: draft.name)
      reviewDivider
      reviewRow(title: "Strategy", value: draft.selectedStrategy?.name ?? "NFC")
      reviewDivider
      reviewRow(
        title: "Apps", value: FamilyActivityUtil.getCountDisplayText(draft.selectedActivity))
      reviewDivider
      reviewRow(title: "Domains", value: domainSummary)
      reviewDivider
      reviewRow(title: "Schedule", value: scheduleSummary)
      reviewDivider
      reviewRow(title: "Breaks", value: breaksSummary)
      reviewDivider
      reviewRow(title: "Safeguards", value: safeguardsSummary)
      reviewDivider
      reviewRow(title: "Notifications", value: notificationsSummary)
    }
  }

  private func reviewRow(title: String, value: String) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 16) {
      Text(title)
        .font(.body)
        .fontWeight(.medium)
        .foregroundStyle(AimPalette.cream)
        .frame(width: 118, alignment: .leading)

      Text(value)
        .font(.body)
        .foregroundStyle(AimPalette.muted)
        .multilineTextAlignment(.trailing)
        .lineLimit(2)
        .minimumScaleFactor(0.85)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
    .padding(.vertical, 12)
  }

  private var reviewDivider: some View {
    Rectangle()
      .fill(AimPalette.hairline)
      .frame(height: 1)
      .padding(.leading, 118)
  }

  private var domainSummary: String {
    if draft.domains.isEmpty {
      return "No websites added"
    }

    return "\(draft.domains.count) website\(draft.domains.count == 1 ? "" : "s")"
  }

  private var scheduleSummary: String {
    return draft.schedule.days.isEmpty ? "No schedule" : draft.schedule.summaryText
  }

  private var breaksSummary: String {
    if !draft.selectedStrategyAllowsTimedBreaks {
      return "Not needed"
    }

    guard draft.enableBreaks else {
      return "Disabled"
    }

    if draft.allowMultipleBreaks {
      return "\(draft.breakTimeInMinutes)-minute breaks, repeatable"
    }

    return "One \(draft.breakTimeInMinutes)-minute break"
  }

  private var safeguardsSummary: String {
    var enabled: [String] = []

    if draft.enableHardMode && draft.selectedStrategyAllowsHardMode {
      enabled.append("Hard Mode for \(DateFormatters.formatMinutes(draft.hardModeDurationInMinutes))")
    }

    if draft.enableStrictMode {
      enabled.append("Apps can't be deleted")
    }

    if draft.enableBlockAppInstallation {
      enabled.append("Apps can't be installed")
    }

    if draft.disableBackgroundStops {
      enabled.append("Aim required to stop")
    }

    if !draft.enableEmergencyUnblock {
      enabled.append("Emergency unblock off")
    }

    return enabled.isEmpty ? "Default" : enabled.joined(separator: ", ")
  }

  private var notificationsSummary: String {
    var enabled: [String] = []

    if draft.enableLiveActivity {
      enabled.append("Live Activity on")
    }

    if draft.enableBlockingWarnings {
      enabled.append("Heads-up before blocking")
    }

    if draft.enableReminder {
      enabled.append("Reminder")
    }

    return enabled.isEmpty ? "Disabled" : enabled.joined(separator: ", ")
  }
}

#Preview {
  GuidedBlockedProfileCreationView()
    .environmentObject(NFCWriter())
    .environmentObject(StrategyManager())
    .modelContainer(for: BlockedProfiles.self, inMemory: true)
}
