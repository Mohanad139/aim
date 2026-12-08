import SwiftData
import SwiftUI

struct ProfileDebugCard: View {
  let profile: BlockedProfiles

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      // Basic Info
      Group {
        DebugRow(label: "ID", value: profile.id.uuidString)
        DebugRow(label: "Name", value: profile.name)
        DebugRow(label: "Created At", value: DateFormatters.formatDate(profile.createdAt))
        DebugRow(label: "Updated At", value: DateFormatters.formatDate(profile.updatedAt))
        DebugRow(label: "Order", value: "\(profile.order)")
      }

      Divider()

      // Strategy & Features
      Group {
        DebugRow(label: "Strategy ID", value: profile.blockingStrategyId ?? "nil")
        DebugRow(label: "Live Activity On", value: "\(profile.enableLiveActivity)")
        DebugRow(label: "Breaks On", value: "\(profile.enableBreaks)")
        DebugRow(label: "Break Length (min)", value: "\(profile.breakTimeInMinutes)")
        DebugRow(label: "Multiple Breaks On", value: "\(profile.allowMultipleBreaks)")
        DebugRow(label: "Strict Mode On", value: "\(profile.enableStrictMode)")
        DebugRow(label: "Allow List On", value: "\(profile.enableAllowMode)")
        DebugRow(
          label: "Allow List Domains On",
          value: "\(profile.enableAllowModeDomains)"
        )
        DebugRow(
          label: "Adult Filter On",
          value: "\(profile.enableAdultContentBlocking)"
        )
        DebugRow(label: "Mac Sync On", value: "\(profile.enableMacSync)")
        DebugRow(
          label: "Background Stops Off",
          value: "\(profile.disableBackgroundStops)"
        )
      }

      Divider()

      // Reminders
      Group {
        DebugRow(
          label: "Reminder After (sec)",
          value: profile.reminderTimeInSeconds.map { "\($0)" } ?? "nil"
        )
        DebugRow(
          label: "Reminder Text",
          value: profile.customReminderMessage ?? "nil"
        )
      }

      Divider()

      // Physical Unlock
      Group {
        let physicalUnblockItems = profile.physicalUnblockItems ?? []

        DebugRow(label: "Hardware Unlocks", value: "\(physicalUnblockItems.count)")

        ForEach(physicalUnblockItems) { item in
          DebugRow(label: item.type.displayName, value: item.name)
        }
      }

      Divider()

      // Sessions & Activity
      Group {
        DebugRow(label: "Session Count", value: "\(profile.sessions.count)")
        DebugRow(
          label: "Running Schedule Activity",
          value: profile.activeScheduleTimerActivity?.rawValue ?? "nil"
        )
      }
    }
  }
}

#Preview {
  let profile = BlockedProfiles(
    name: "Work Focus",
    blockingStrategyId: NFCBlockingStrategy.id,
    enableLiveActivity: true,
    reminderTimeInSeconds: 3600,
    customReminderMessage: "Time to lock in.",
    enableBreaks: true,
    enableStrictMode: false,
    enableAllowMode: false,
    order: 0
  )

  return ProfileDebugCard(profile: profile)
    .padding()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}

#Preview("Profile, NFC tag") {
  let profile = BlockedProfiles(
    name: "Deep Work",
    blockingStrategyId: NFCBlockingStrategy.id,
    enableLiveActivity: false,
    enableBreaks: false,
    enableStrictMode: true,
    order: 1,
    physicalUnblockItems: [
      PhysicalUnblockItem(name: "Desk Tag", type: .nfc, codeValue: "ABC123DEF456")
    ]
  )

  return ProfileDebugCard(profile: profile)
    .padding()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}

#Preview("Profile, scheduled") {
  let schedule = BlockedProfileSchedule(
    days: [.monday, .tuesday, .wednesday, .thursday, .friday],
    startHour: 9,
    startMinute: 0,
    endHour: 17,
    endMinute: 0
  )

  let profile = BlockedProfiles(
    name: "Weekday Mornings",
    blockingStrategyId: ManualBlockingStrategy.id,
    enableLiveActivity: true,
    enableBreaks: true,
    order: 2,
    schedule: schedule,
    disableBackgroundStops: true
  )

  return ProfileDebugCard(profile: profile)
    .padding()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}
