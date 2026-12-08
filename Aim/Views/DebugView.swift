import DeviceActivity
import FamilyControls
import SwiftData
import SwiftUI

struct DebugView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(\.dismiss) private var dismiss

  @EnvironmentObject var strategyManager: StrategyManager

  @Query(sort: \BlockedProfiles.order) private var allProfiles: [BlockedProfiles]

  @State private var activeProfile: BlockedProfiles?
  @State private var showCopyConfirmation = false

  private var deviceActivities: [DeviceActivityName] {
    DeviceActivityCenterUtil.getDeviceActivities()
  }

  var body: some View {
    NavigationView {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          // Strategy Manager Section (always shown)
          DebugSection(title: "Session Engine") {
            StrategyManagerDebugCard(strategyManager: strategyManager)
          }

          // Active Session Section (if available)
          if let session = strategyManager.activeSession {
            DebugSection(title: "Running Session") {
              SessionDebugCard(session: session)
            }
          }

          DebugSection(title: "Soft Unblock State") {
            SoftUnblockDebugCard(diagnostics: makeSoftUnblockDiagnostics())
          }

          // Device Activities Section (always shown)
          DebugSection(title: "Screen Time Monitors (\(deviceActivities.count))") {
            DeviceActivitiesDebugCard(
              activities: deviceActivities,
              profileId: activeProfile?.id
            )
          }

          // All Profiles Section
          if !allProfiles.isEmpty {
            DebugSection(title: "Saved Profiles (\(allProfiles.count))") {
              VStack(alignment: .leading, spacing: 16) {
                ForEach(allProfiles) { profile in
                  VStack(alignment: .leading, spacing: 8) {
                    Text(profile.name)
                      .font(.aimDisplay(16, weight: .semibold))
                      .foregroundStyle(AimPalette.cream)

                    ProfileDebugCard(profile: profile)

                    if let schedule = profile.schedule {
                      ScheduleDebugCard(schedule: schedule)
                    }

                    DebugSection(title: "Chosen Apps and Sites") {
                      SelectedActivityDebugCard(selection: profile.selectedActivity)
                    }

                    if let domains = profile.domains, !domains.isEmpty {
                      DebugSection(title: "Websites (\(domains.count))") {
                        DomainsDebugCard(domains: domains)
                      }
                    }
                  }
                  .padding(.vertical, 8)

                  if profile.id != allProfiles.last?.id {
                    Rectangle()
                      .fill(AimPalette.hairline)
                      .frame(height: 1)
                  }
                }
              }
            }
          }
        }
        .padding()
      }
      .scrollContentBackground(.hidden)
      .aimBackground()
      .navigationTitle("Debug Mode")
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(action: { dismiss() }) {
            Image(systemName: "xmark")
          }
          .accessibilityLabel("Cancel")
        }

        ToolbarItem(placement: .topBarTrailing) {
          Button(action: { copyToMarkdown() }) {
            Image(systemName: "doc.on.doc")
          }
          .accessibilityLabel("Copy Markdown Report")
        }
      }
      .onAppear {
        loadActiveProfile()
      }
      .refreshable {
        loadActiveProfile()
      }
      .alert("Report Copied", isPresented: $showCopyConfirmation) {
        Button("OK", role: .cancel) {}
      } message: {
        Text("The diagnostics report is on your clipboard as Markdown.")
      }
    }
  }

  private func loadActiveProfile() {
    if let session = strategyManager.activeSession {
      activeProfile = session.blockedProfile
    }
  }

  private func copyToMarkdown() {
    let softUnblockDiagnostics = makeSoftUnblockDiagnostics()
    var markdown = "# Aim Diagnostics\n\n"

    // Strategy Manager Section (always shown)
    markdown += "## Session Engine\n\n"
    markdown += "- **Session running:** \(strategyManager.activeSession != nil ? "Yes" : "No")\n"
    markdown += "- **Time elapsed:** \(Int(strategyManager.elapsedTime))s\n"
    markdown += "- **Timer running:** \(strategyManager.timer != nil ? "Yes" : "No")\n\n"

    // Active Session Section (if available)
    if let session = strategyManager.activeSession {
      markdown += "## Running Session\n\n"
      markdown += "- **Session UUID:** \(session.id)\n"
      markdown += "- **Started by tag:** \(session.tag)\n"
      markdown += "- **Running:** \(session.isActive ? "Yes" : "No")\n"
      markdown += "- **Start:** \(DateFormatters.formatDate(session.startTime))\n"

      if let endTime = session.endTime {
        markdown += "- **End:** \(DateFormatters.formatDate(endTime))\n"
      }

      markdown += "- **Break ready:** \(session.isBreakAvailable ? "Yes" : "No")\n"
      markdown += "- **On break:** \(session.isBreakActive ? "Yes" : "No")\n"
      markdown +=
        "- **Break time used:** \(DateFormatters.formatDuration(session.usedBreakDurationInSeconds))\n"
      markdown +=
        "- **Break time left:** \(DateFormatters.formatDuration(session.remainingBreakAllowance()))\n"

      if let breakStartTime = session.breakStartTime {
        markdown += "- **Break start:** \(DateFormatters.formatDate(breakStartTime))\n"
      }

      if let breakEndTime = session.breakEndTime {
        markdown += "- **Break end:** \(DateFormatters.formatDate(breakEndTime))\n"
      }

      markdown += "- **Forced start:** \(session.forceStarted ? "Yes" : "No")\n"
      markdown += "- **Length:** \(DateFormatters.formatDuration(session.duration))\n\n"
    }

    markdown += softUnblockDiagnostics.markdown()

    // Device Activities Section (always shown)
    markdown += "## Screen Time Monitors (\(deviceActivities.count))\n\n"
    if deviceActivities.isEmpty {
      markdown += "Nothing is scheduled with Screen Time.\n\n"
    } else {
      for (index, activity) in deviceActivities.enumerated() {
        markdown += "### Monitor \(index + 1)\n"
        markdown += "- **Identifier:** \(activity.rawValue)\n"
        markdown += "- **Kind:** \(activityType(for: activity))\n"
        if let profileId = activeProfile?.id {
          markdown +=
            "- **Belongs to running profile:** \(isActivityForProfile(activity, profileId: profileId) ? "Yes" : "No")\n"
        }
        markdown += "\n"
      }
    }

    // All Profiles Section
    if !allProfiles.isEmpty {
      markdown += "## Saved Profiles (\(allProfiles.count))\n\n"

      for (index, profile) in allProfiles.enumerated() {
        markdown += "### \(index + 1). \(profile.name)\n\n"
        markdown += "- **UUID:** \(profile.id.uuidString)\n"
        markdown += "- **Created on:** \(DateFormatters.formatDate(profile.createdAt))\n"
        markdown += "- **Last changed:** \(DateFormatters.formatDate(profile.updatedAt))\n"
        markdown += "- **Position:** \(profile.order)\n"

        if let strategyId = profile.blockingStrategyId {
          markdown += "- **Method ID:** \(strategyId)\n"
        }

        markdown += "- **Allow list (apps):** \(profile.enableAllowMode ? "Yes" : "No")\n"
        markdown += "- **Allow list (websites):** \(profile.enableAllowModeDomains ? "Yes" : "No")\n"
        markdown += "- **Sync to Mac:** \(profile.enableMacSync ? "Enabled" : "Disabled")\n"
        markdown +=
          "- **Adult site filter:** \(profile.enableAdultContentBlocking ? "Enabled" : "Disabled")\n"
        markdown += "- **Lock Screen activity:** \(profile.enableLiveActivity ? "Enabled" : "Disabled")\n"
        markdown += "- **Timed breaks:** \(profile.enableBreaks ? "Enabled" : "Disabled")\n"
        markdown +=
          "- **Repeat breaks:** \(profile.allowMultipleBreaks ? "Enabled" : "Disabled")\n"
        markdown += "- **Block app deletion:** \(profile.enableStrictMode ? "Enabled" : "Disabled")\n"
        markdown +=
          "- **Block app installs:** \(profile.enableBlockAppInstallation ? "Enabled" : "Disabled")\n"
        markdown +=
          "- **Stop only inside Aim:** \(profile.disableBackgroundStops ? "Yes" : "No")\n"

        if let reminderTime = profile.reminderTimeInSeconds {
          markdown += "- **Reminder after:** \(reminderTime / 60) min\n"
        }

        if let customMessage = profile.customReminderMessage, !customMessage.isEmpty {
          markdown += "- **Reminder text:** \(customMessage)\n"
        }

        if let physicalUnblockItems = profile.physicalUnblockItems, !physicalUnblockItems.isEmpty {
          markdown += "- **Unlock tags and codes:** \(physicalUnblockItems.count)\n"

          for item in physicalUnblockItems {
            markdown += "  - \(item.name) (\(item.type.displayName))\n"
          }
        }

        markdown += "- **Sessions logged:** \(profile.sessions.count)\n"

        // Schedule Section
        if let schedule = profile.schedule {
          markdown += "\n**Schedule:**\n\n"

          if schedule.days.isEmpty {
            markdown += "- **Runs on:** Every day\n"
          } else {
            let dayNames = schedule.days.sorted(by: { $0.rawValue < $1.rawValue }).map { $0.name }
              .joined(separator: ", ")
            markdown += "- **Runs on:** \(dayNames)\n"
          }

          markdown +=
            "- **Starts:** \(String(format: "%02d:%02d", schedule.startHour, schedule.startMinute))\n"
          markdown +=
            "- **Ends:** \(String(format: "%02d:%02d", schedule.endHour, schedule.endMinute))\n"
          markdown += "- **Schedule changed:** \(DateFormatters.formatDate(schedule.updatedAt))\n"
        }

        // Selected Activity Section
        markdown += "\n**Chosen apps and sites:**\n\n"
        markdown += "- **Apps:** \(profile.selectedActivity.applicationTokens.count)\n"
        markdown += "- **App categories:** \(profile.selectedActivity.categoryTokens.count)\n"
        markdown += "- **Website tokens:** \(profile.selectedActivity.webDomainTokens.count)\n"

        // Domains Section
        if let domains = profile.domains, !domains.isEmpty {
          markdown += "\n**Websites (\(domains.count)):**\n\n"
          for domain in domains {
            markdown += "- `\(domain)`\n"
          }
        }

        markdown += "\n"
      }
    }

    // Copy to clipboard
    UIPasteboard.general.string = markdown
    showCopyConfirmation = true
  }

  private func activityType(for activity: DeviceActivityName) -> String {
    let rawValue = activity.rawValue

    if rawValue.hasPrefix(SoftUnblockGrantScheduler.activityId) {
      return "Soft unblock grant"
    } else if rawValue.hasPrefix(BreakTimerActivity.id) {
      return "Break timer"
    } else if rawValue.hasPrefix(PauseTimerActivity.id) {
      return "Pause timer"
    } else if rawValue.hasPrefix(StrategyTimerActivity.id) {
      return "Method timer"
    } else if rawValue.hasPrefix(ScheduleTimerActivity.id) {
      return "Schedule monitor"
    } else {
      // Check if it's a UUID (legacy schedule format)
      if UUID(uuidString: rawValue) != nil {
        return "Schedule monitor (old format)"
      }
      return "Unknown"
    }
  }

  private func isActivityForProfile(_ activity: DeviceActivityName, profileId: UUID) -> Bool {
    let rawValue = activity.rawValue
    let profileIdString = profileId.uuidString

    if let identifiers = SoftUnblockGrantScheduler.identifiers(from: activity) {
      return identifiers.profileId == profileId
    }

    // Check if it's a break timer activity for this profile
    if rawValue.hasPrefix(BreakTimerActivity.id) {
      return rawValue.hasSuffix(profileIdString)
    }

    // Check if it's a pause timer activity for this profile
    if rawValue.hasPrefix(PauseTimerActivity.id) {
      return rawValue.hasSuffix(profileIdString)
    }

    // Check if it's a strategy timer activity for this profile
    if rawValue.hasPrefix(StrategyTimerActivity.id) {
      return rawValue.hasSuffix(profileIdString)
    }

    // Check if it's a schedule timer activity for this profile
    if rawValue.hasPrefix(ScheduleTimerActivity.id) {
      return rawValue.hasSuffix(profileIdString)
    }

    // Check if it's a legacy schedule format (just the UUID)
    return rawValue == profileIdString
  }

  private func makeSoftUnblockDiagnostics(
    capturedAt: Date = Date()
  ) -> SoftUnblockDiagnostics {
    let store = SoftUnblockGrantStore.debugSnapshot()
    let sharedSnapshots = SharedData.profileSnapshots
    let activeProfileId = store.activeSession?.profileId
    let modelProfilesById = Dictionary(uniqueKeysWithValues: allProfiles.map { ($0.id, $0) })
    let sharedProfilesById = Dictionary(
      uniqueKeysWithValues: sharedSnapshots.values.map { ($0.id, $0) }
    )
    let softUnblockStrategyIds: Set<String> = [
      NFCSoftUnblockBlockingStrategy.id,
      QRSoftUnblockBlockingStrategy.id,
    ]
    let modelSoftUnblockIds: [UUID] = allProfiles.compactMap { profile -> UUID? in
      guard let strategyId = profile.blockingStrategyId else { return nil }
      return softUnblockStrategyIds.contains(strategyId) ? profile.id : nil
    }
    let sharedSoftUnblockIds: [UUID] = sharedSnapshots.values.compactMap {
      profile -> UUID? in
      guard let strategyId = profile.blockingStrategyId else { return nil }
      return softUnblockStrategyIds.contains(strategyId) ? profile.id : nil
    }
    var profileIds = Set(modelSoftUnblockIds + sharedSoftUnblockIds)
    if let activeProfileId {
      profileIds.insert(activeProfileId)
    }

    let configurations: [SoftUnblockDiagnostics.ProfileConfiguration] = profileIds.compactMap {
      profileId -> SoftUnblockDiagnostics.ProfileConfiguration? in
      let modelProfile = modelProfilesById[profileId]
      let sharedProfile = sharedProfilesById[profileId]
      guard modelProfile != nil || sharedProfile != nil else { return nil }

      return SoftUnblockDiagnostics.ProfileConfiguration(
        id: profileId,
        name: modelProfile?.name ?? sharedProfile?.name ?? "Unnamed profile",
        modelStrategyId: modelProfile?.blockingStrategyId,
        modelStrategyData: modelProfile?.strategyData,
        sharedSnapshot: sharedProfile
      )
    }
    .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

    return SoftUnblockDiagnostics(
      capturedAt: capturedAt,
      store: store,
      sharedSession: SharedData.getActiveSharedSession(),
      profileConfigurations: configurations,
      activities: deviceActivities
    )
  }
}

#Preview {
  DebugView()
    .environmentObject(StrategyManager.shared)
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self], inMemory: true)
}
