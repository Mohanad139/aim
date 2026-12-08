import DeviceActivity
import Foundation
import SwiftUI

struct SoftUnblockDiagnostics {
  struct ProfileConfiguration: Identifiable {
    let id: UUID
    let name: String
    let modelStrategyId: String?
    let modelStrategyData: Data?
    let sharedSnapshot: SharedData.ProfileSnapshot?

    var modelConfiguration: SoftUnblockStrategyData? {
      decode(modelStrategyData)
    }

    var sharedConfiguration: SoftUnblockStrategyData? {
      decode(sharedSnapshot?.strategyData)
    }

    var isInSync: Bool {
      modelStrategyId == sharedSnapshot?.blockingStrategyId
        && modelStrategyData == sharedSnapshot?.strategyData
    }

    private func decode(_ data: Data?) -> SoftUnblockStrategyData? {
      guard let data else { return nil }
      return try? JSONDecoder().decode(SoftUnblockStrategyData.self, from: data)
    }
  }

  let capturedAt: Date
  let store: SoftUnblockGrantStore.DebugSnapshot
  let sharedSession: SharedData.SessionSnapshot?
  let profileConfigurations: [ProfileConfiguration]
  let activities: [DeviceActivityName]

  var grantActivities: [DeviceActivityName] {
    activities.filter { $0.rawValue.hasPrefix("\(SoftUnblockGrantScheduler.activityId):") }
  }

  var activeGrantCount: Int {
    store.grants.filter(isEffective).count
  }

  var expiredGrantCount: Int {
    store.grants.filter { $0.isExpired(at: capturedAt) }.count
  }

  var orphanedGrantCount: Int {
    store.grants.filter { !matchesActiveGrantSession($0) }.count
  }

  func isEffective(_ grant: SoftUnblockGrant) -> Bool {
    matchesActiveGrantSession(grant) && !grant.isExpired(at: capturedAt)
  }

  func matchesActiveGrantSession(_ grant: SoftUnblockGrant) -> Bool {
    store.activeSession?.sessionId == grant.sessionId
      && store.activeSession?.profileId == grant.profileId
  }

  func activityIdentifiers(
    for activity: DeviceActivityName
  ) -> SoftUnblockGrantScheduler.ActivityIdentifiers? {
    SoftUnblockGrantScheduler.identifiers(from: activity)
  }

  func hasStoredGrant(for activity: DeviceActivityName) -> Bool {
    guard let identifiers = activityIdentifiers(for: activity) else { return false }
    return store.grants.contains {
      $0.id == identifiers.grantId
        && $0.sessionId == identifiers.sessionId
        && $0.profileId == identifiers.profileId
    }
  }

  func activitySchedule(for activity: DeviceActivityName) -> DeviceActivitySchedule? {
    DeviceActivityCenter().schedule(for: activity)
  }

  func markdown() -> String {
    var markdown = "## Temporary Access Report\n\n"
    markdown += "- **Snapshot Time:** \(format(capturedAt))\n"
    markdown += "- **Has Stored Session:** \(yesNo(store.hasStoredActiveSession))\n"
    markdown += "- **Session Readable:** \(yesNo(store.activeSession != nil))\n"

    if let activeSession = store.activeSession {
      markdown += "- **Allowance Session:** \(activeSession.sessionId)\n"
      markdown += "- **Allowance Profile:** \(activeSession.profileId.uuidString)\n"
      markdown += "- **Unblock Limit:** \(activeSession.maximumUnblockCount)\n"
      markdown += "- **Unblocks Used:** \(activeSession.usedUnblockCount)\n"
      markdown += "- **Unblocks Left:** \(activeSession.remainingUnblockCount)\n"
      markdown +=
        "- **Refill Interval:** \(resetInterval(activeSession.allowanceResetIntervalInHours))\n"
      markdown +=
        "- **Window Opened:** \(format(activeSession.allowanceWindowStartedAt))\n"
      markdown +=
        "- **Next Refill:** \(activeSession.nextAllowanceResetAt.map(format) ?? "Never")\n"
    }

    if let sharedSession {
      markdown += "- **App Group Session:** \(sharedSession.id)\n"
      markdown += "- **App Group Profile:** \(sharedSession.blockedProfileId.uuidString)\n"
      markdown += "- **App Group Tag:** \(sharedSession.tag)\n"
      markdown += "- **App Group Start Time:** \(format(sharedSession.startTime))\n"
      markdown +=
        "- **Allowance and App Group Agree:** \(yesNo(store.activeSession?.sessionId == sharedSession.id && store.activeSession?.profileId == sharedSession.blockedProfileId))\n"
    } else {
      markdown += "- **App Group Session:** None\n"
    }

    markdown += "- **Grant Entries Saved:** \(store.storedGrantEntryCount)\n"
    markdown += "- **Grants Read:** \(store.grants.count)\n"
    markdown += "- **Grants in Effect:** \(activeGrantCount)\n"
    markdown += "- **Grants Expired:** \(expiredGrantCount)\n"
    markdown += "- **Grants Without Session:** \(orphanedGrantCount)\n"
    markdown += "- **Grants Unreadable:** \(store.undecodableGrantKeys.count)\n"
    markdown += "- **Grant Timers:** \(grantActivities.count)\n\n"

    markdown += "### Start Method Config\n\n"
    if profileConfigurations.isEmpty {
      markdown += "No profile uses temporary access.\n\n"
    } else {
      for profile in profileConfigurations {
        markdown += "#### Profile: \(profile.name)\n\n"
        markdown += "- **Profile Identifier:** \(profile.id.uuidString)\n"
        markdown += "- **Model Start Method:** \(profile.modelStrategyId ?? "None")\n"
        appendConfiguration(
          label: "Model",
          data: profile.modelStrategyData,
          configuration: profile.modelConfiguration,
          to: &markdown
        )
        markdown += "- **Has Shared Snapshot:** \(yesNo(profile.sharedSnapshot != nil))\n"
        markdown +=
          "- **Snapshot Start Method:** \(profile.sharedSnapshot?.blockingStrategyId ?? "None")\n"
        appendConfiguration(
          label: "Shared",
          data: profile.sharedSnapshot?.strategyData,
          configuration: profile.sharedConfiguration,
          to: &markdown
        )
        markdown += "- **Model and Snapshot Agree:** \(yesNo(profile.isInSync))\n\n"
      }
    }

    markdown += "### Saved Grants\n\n"
    if store.grants.isEmpty {
      markdown += "No readable grants saved.\n\n"
    } else {
      for (index, grant) in store.grants.enumerated() {
        markdown += "#### Grant #\(index + 1)\n\n"
        markdown += "- **Grant Identifier:** \(grant.id.uuidString)\n"
        markdown += "- **Session Identifier:** \(grant.sessionId)\n"
        markdown += "- **Profile Identifier:** \(grant.profileId.uuidString)\n"
        markdown += "- **Target Kind:** \(resourceType(grant.resource))\n"
        markdown += "- **Token Hash:** \(tokenFingerprint(grant.resource))\n"
        markdown += "- **Created:** \(format(grant.createdAt))\n"
        markdown += "- **Expires:** \(format(grant.expiresAt))\n"
        markdown += "- **Is Expired:** \(yesNo(grant.isExpired(at: capturedAt)))\n"
        markdown +=
          "- **Belongs to Current Session:** \(yesNo(matchesActiveGrantSession(grant)))\n"
        markdown += "- **In Effect:** \(yesNo(isEffective(grant)))\n\n"
      }
    }

    if !store.undecodableGrantKeys.isEmpty {
      markdown += "### Unreadable Grant Keys\n\n"
      for key in store.undecodableGrantKeys {
        markdown += "- Key: `\(key)`\n"
      }
      markdown += "\n"
    }

    markdown += "### Grant Timers\n\n"
    if grantActivities.isEmpty {
      markdown += "No grant timers scheduled.\n\n"
    } else {
      for (index, activity) in grantActivities.enumerated() {
        markdown += "#### Grant Timer #\(index + 1)\n\n"
        markdown += "- **Activity Name:** \(activity.rawValue)\n"
        if let identifiers = activityIdentifiers(for: activity) {
          markdown += "- **Profile Identifier:** \(identifiers.profileId.uuidString)\n"
          markdown += "- **Session Identifier:** \(identifiers.sessionId)\n"
          markdown += "- **Grant Identifier:** \(identifiers.grantId.uuidString)\n"
          markdown += "- **Saved Grant Found:** \(yesNo(hasStoredGrant(for: activity)))\n"
        } else {
          markdown += "- **IDs Readable:** No\n"
        }
        if let schedule = activitySchedule(for: activity) {
          markdown += "- **Window Start:** \(format(schedule.intervalStart))\n"
          markdown += "- **Window End:** \(format(schedule.intervalEnd))\n"
          markdown += "- **Repeating:** \(yesNo(schedule.repeats))\n"
          if let nextInterval = schedule.nextInterval {
            markdown += "- **Next Start:** \(format(nextInterval.start))\n"
            markdown += "- **Next End:** \(format(nextInterval.end))\n"
          }
        } else {
          markdown += "- **Has Schedule:** No\n"
        }
        markdown += "\n"
      }
    }

    return markdown
  }

  private func appendConfiguration(
    label: String,
    data: Data?,
    configuration: SoftUnblockStrategyData?,
    to markdown: inout String
  ) {
    markdown += "- **\(label) Payload Bytes:** \(data?.count.description ?? "None")\n"
    markdown += "- **\(label) Payload Readable:** \(yesNo(configuration != nil))\n"
    if let configuration {
      markdown +=
        "- **\(label) Open Length:** \(configuration.accessDurationInMinutes) minutes\n"
      markdown += "- **\(label) Unblock Limit:** \(configuration.maximumUnblockCount)\n"
      markdown +=
        "- **\(label) Refill Interval:** \(resetInterval(configuration.allowanceResetIntervalInHours))\n"
    }
  }

  private func format(_ date: Date) -> String {
    ISO8601DateFormatter().string(from: date)
  }

  private func format(_ components: DateComponents) -> String {
    guard let date = Calendar.current.date(from: components) else {
      return String(describing: components)
    }
    return format(date)
  }

  private func yesNo(_ value: Bool) -> String {
    value ? "Yes" : "No"
  }

  private func resetInterval(_ hours: Int?) -> String {
    hours.map { "Refills every \($0) hours" } ?? "Never"
  }
}

struct SoftUnblockDebugCard: View {
  let diagnostics: SoftUnblockDiagnostics

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      DebugRow(label: "Snapshot Time", value: format(diagnostics.capturedAt))
      DebugRow(
        label: "Has Stored Session",
        value: "\(diagnostics.store.hasStoredActiveSession)"
      )
      DebugRow(
        label: "Session Readable",
        value: "\(diagnostics.store.activeSession != nil)"
      )

      if let activeSession = diagnostics.store.activeSession {
        DebugRow(label: "Allowance Session", value: activeSession.sessionId)
        DebugRow(label: "Allowance Profile", value: activeSession.profileId.uuidString)
        DebugRow(label: "Unblock Limit", value: "\(activeSession.maximumUnblockCount)")
        DebugRow(label: "Unblocks Used", value: "\(activeSession.usedUnblockCount)")
        DebugRow(label: "Unblocks Left", value: "\(activeSession.remainingUnblockCount)")
        DebugRow(
          label: "Refill Interval",
          value: resetInterval(activeSession.allowanceResetIntervalInHours)
        )
        DebugRow(
          label: "Window Opened",
          value: format(activeSession.allowanceWindowStartedAt)
        )
        DebugRow(
          label: "Next Refill",
          value: activeSession.nextAllowanceResetAt.map(format) ?? "Never"
        )
      }

      if let sharedSession = diagnostics.sharedSession {
        DebugRow(label: "App Group Session", value: sharedSession.id)
        DebugRow(label: "App Group Profile", value: sharedSession.blockedProfileId.uuidString)
        DebugRow(
          label: "Allowance/App Group Agree",
          value:
            "\(diagnostics.store.activeSession?.sessionId == sharedSession.id && diagnostics.store.activeSession?.profileId == sharedSession.blockedProfileId)"
        )
      } else {
        DebugRow(label: "App Group Session", value: "None")
      }

      DebugRow(label: "Grant Entries Saved", value: "\(diagnostics.store.storedGrantEntryCount)")
      DebugRow(label: "Grants Read", value: "\(diagnostics.store.grants.count)")
      DebugRow(label: "Grants in Effect", value: "\(diagnostics.activeGrantCount)")
      DebugRow(label: "Grants Expired", value: "\(diagnostics.expiredGrantCount)")
      DebugRow(label: "Grants Without Session", value: "\(diagnostics.orphanedGrantCount)")
      DebugRow(
        label: "Grants Unreadable",
        value: "\(diagnostics.store.undecodableGrantKeys.count)"
      )
      DebugRow(label: "Grant Timers", value: "\(diagnostics.grantActivities.count)")

      configurationDetails
      grantDetails
      undecodableGrantDetails
      activityDetails
    }
  }

  @ViewBuilder
  private var configurationDetails: some View {
    Divider()
    Text("Start Method Config")
      .font(.caption)
      .foregroundColor(.secondary)
      .bold()

    if diagnostics.profileConfigurations.isEmpty {
      Text("No profile uses temporary access")
        .font(.caption)
        .foregroundColor(.secondary)
    } else {
      ForEach(diagnostics.profileConfigurations) { profile in
        VStack(alignment: .leading, spacing: 4) {
          Text(profile.name)
            .font(.caption)
            .foregroundColor(.secondary)
            .bold()
          DebugRow(label: "Profile Identifier", value: profile.id.uuidString)
          DebugRow(label: "Model Start Method", value: profile.modelStrategyId ?? "None")
          DebugRow(label: "Model Payload Bytes", value: byteCount(profile.modelStrategyData))
          DebugRow(
            label: "Model Open Length",
            value: duration(profile.modelConfiguration)
          )
          DebugRow(
            label: "Model Open Limit",
            value: unblockLimit(profile.modelConfiguration)
          )
          DebugRow(
            label: "Model Refill Interval",
            value: configurationResetInterval(profile.modelConfiguration)
          )
          DebugRow(
            label: "Has Shared Snapshot",
            value: "\(profile.sharedSnapshot != nil)"
          )
          DebugRow(
            label: "Snapshot Start Method",
            value: profile.sharedSnapshot?.blockingStrategyId ?? "None"
          )
          DebugRow(
            label: "Snapshot Payload Bytes",
            value: byteCount(profile.sharedSnapshot?.strategyData)
          )
          DebugRow(
            label: "Snapshot Open Length",
            value: duration(profile.sharedConfiguration)
          )
          DebugRow(
            label: "Snapshot Open Limit",
            value: unblockLimit(profile.sharedConfiguration)
          )
          DebugRow(
            label: "Snapshot Refill Interval",
            value: configurationResetInterval(profile.sharedConfiguration)
          )
          DebugRow(label: "Model and Snapshot Agree", value: "\(profile.isInSync)")
        }
      }
    }
  }

  @ViewBuilder
  private var grantDetails: some View {
    Divider()
    Text("Saved Grants")
      .font(.caption)
      .foregroundColor(.secondary)
      .bold()

    if diagnostics.store.grants.isEmpty {
      Text("No readable grants saved")
        .font(.caption)
        .foregroundColor(.secondary)
    } else {
      ForEach(diagnostics.store.grants) { grant in
        VStack(alignment: .leading, spacing: 4) {
          Text(grant.id.uuidString)
            .font(.caption)
            .foregroundColor(.secondary)
            .bold()
          DebugRow(label: "Session Identifier", value: grant.sessionId)
          DebugRow(label: "Profile Identifier", value: grant.profileId.uuidString)
          DebugRow(label: "Target Kind", value: resourceType(grant.resource))
          DebugRow(label: "Token Hash", value: tokenFingerprint(grant.resource))
          DebugRow(label: "Created", value: format(grant.createdAt))
          DebugRow(label: "Expires", value: format(grant.expiresAt))
          DebugRow(label: "Is Expired", value: "\(grant.isExpired(at: diagnostics.capturedAt))")
          DebugRow(
            label: "Belongs to Current Session",
            value: "\(diagnostics.matchesActiveGrantSession(grant))"
          )
          DebugRow(label: "In Effect", value: "\(diagnostics.isEffective(grant))")
        }
      }
    }
  }

  @ViewBuilder
  private var undecodableGrantDetails: some View {
    if !diagnostics.store.undecodableGrantKeys.isEmpty {
      Divider()
      Text("Unreadable Grant Keys")
        .font(.caption)
        .foregroundColor(.secondary)
        .bold()

      ForEach(diagnostics.store.undecodableGrantKeys, id: \.self) { key in
        DebugRow(label: "Saved Key", value: key)
      }
    }
  }

  @ViewBuilder
  private var activityDetails: some View {
    Divider()
    Text("Grant Timers")
      .font(.caption)
      .foregroundColor(.secondary)
      .bold()

    if diagnostics.grantActivities.isEmpty {
      Text("No grant timers scheduled")
        .font(.caption)
        .foregroundColor(.secondary)
    } else {
      ForEach(diagnostics.grantActivities, id: \.rawValue) { activity in
        VStack(alignment: .leading, spacing: 4) {
          DebugRow(label: "Activity Name", value: activity.rawValue)
          if let identifiers = diagnostics.activityIdentifiers(for: activity) {
            DebugRow(label: "Profile Identifier", value: identifiers.profileId.uuidString)
            DebugRow(label: "Session Identifier", value: identifiers.sessionId)
            DebugRow(label: "Grant Identifier", value: identifiers.grantId.uuidString)
            DebugRow(
              label: "Saved Grant Found",
              value: "\(diagnostics.hasStoredGrant(for: activity))"
            )
          } else {
            DebugRow(label: "IDs Readable", value: "false")
          }
          if let schedule = diagnostics.activitySchedule(for: activity) {
            DebugRow(label: "Window Start", value: format(schedule.intervalStart))
            DebugRow(label: "Window End", value: format(schedule.intervalEnd))
            DebugRow(label: "Repeating", value: "\(schedule.repeats)")
            if let nextInterval = schedule.nextInterval {
              DebugRow(label: "Next Start", value: format(nextInterval.start))
              DebugRow(label: "Next End", value: format(nextInterval.end))
            }
          } else {
            DebugRow(label: "Has Schedule", value: "false")
          }
        }
      }
    }
  }

  private func byteCount(_ data: Data?) -> String {
    data.map { "\($0.count)" } ?? "None"
  }

  private func duration(_ configuration: SoftUnblockStrategyData?) -> String {
    configuration.map { "\($0.accessDurationInMinutes) min" } ?? "Undecodable"
  }

  private func unblockLimit(_ configuration: SoftUnblockStrategyData?) -> String {
    configuration.map { "\($0.maximumUnblockCount)" } ?? "Undecodable"
  }

  private func configurationResetInterval(
    _ configuration: SoftUnblockStrategyData?
  ) -> String {
    guard let configuration else { return "Undecodable" }
    return resetInterval(configuration.allowanceResetIntervalInHours)
  }

  private func resetInterval(_ hours: Int?) -> String {
    hours.map { "Refills every \($0) hours" } ?? "Never"
  }

  private func format(_ date: Date) -> String {
    ISO8601DateFormatter().string(from: date)
  }

  private func format(_ components: DateComponents) -> String {
    guard let date = Calendar.current.date(from: components) else {
      return String(describing: components)
    }
    return format(date)
  }
}

private func resourceType(_ resource: SoftUnblockResource) -> String {
  switch resource {
  case .application:
    return "Application"
  case .category:
    return "Category"
  }
}

private func tokenFingerprint(_ resource: SoftUnblockResource) -> String {
  let data: Data?
  switch resource {
  case .application(let token):
    data = try? JSONEncoder().encode(token)
  case .category(let token):
    data = try? JSONEncoder().encode(token)
  }

  guard let data else { return "Couldn't encode" }

  var hash: UInt64 = 14_695_981_039_346_656_037
  for byte in data {
    hash ^= UInt64(byte)
    hash = hash &* 1_099_511_628_211
  }

  return String(format: "%016llx, %d bytes", hash, data.count)
}
