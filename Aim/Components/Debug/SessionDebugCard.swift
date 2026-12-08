import SwiftData
import SwiftUI

struct SessionDebugCard: View {
  let session: BlockedProfileSession

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      // Basic Info
      Group {
        DebugRow(label: "Session ID", value: session.id)
        DebugRow(label: "Tag", value: session.tag)
        DebugRow(label: "Start Time", value: DateFormatters.formatDate(session.startTime))
        DebugRow(
          label: "End Time",
          value: session.endTime.map { DateFormatters.formatDate($0) } ?? "none, still running"
        )
        DebugRow(label: "Forced Start", value: "\(session.forceStarted)")
      }

      Divider()

      // Status Flags
      Group {
        DebugRow(label: "Is Active", value: "\(session.isActive)")
        DebugRow(label: "Break Allowed", value: "\(session.isBreakAvailable)")
        DebugRow(label: "On Break", value: "\(session.isBreakActive)")
        DebugRow(label: "Paused", value: "\(session.isPauseActive)")
      }

      Divider()

      // Break Times
      Group {
        DebugRow(
          label: "Break Began",
          value: session.breakStartTime.map { DateFormatters.formatDate($0) } ?? "nil"
        )
        DebugRow(
          label: "Break Finished",
          value: session.breakEndTime.map { DateFormatters.formatDate($0) } ?? "nil"
        )
        DebugRow(
          label: "Break Time Used",
          value: DateFormatters.formatDuration(session.usedBreakDurationInSeconds)
        )
        DebugRow(
          label: "Break Time Left",
          value: DateFormatters.formatDuration(session.remainingBreakAllowance())
        )
      }

      Divider()

      // Pause Times
      Group {
        DebugRow(
          label: "Pause Began",
          value: session.pauseStartTime.map { DateFormatters.formatDate($0) } ?? "nil"
        )
        DebugRow(
          label: "Pause Finished",
          value: session.pauseEndTime.map { DateFormatters.formatDate($0) } ?? "nil"
        )
      }

      Divider()

      // Duration
      DebugRow(label: "Duration", value: DateFormatters.formatDuration(session.duration))
    }
  }
}

#Preview {
  let profile = BlockedProfiles(name: "Work Focus")
  let session = BlockedProfileSession(
    tag: "manual-start",
    blockedProfile: profile,
    forceStarted: false
  )

  return SessionDebugCard(session: session)
    .padding()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}

#Preview("Running, on break") {
  let profile = BlockedProfiles(
    name: "Deep Work",
    enableBreaks: true
  )
  let session = BlockedProfileSession(
    tag: "nfc-scan",
    blockedProfile: profile,
    forceStarted: false
  )
  session.startBreak()

  return SessionDebugCard(session: session)
    .padding()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}

#Preview("Running, paused") {
  let profile = BlockedProfiles(name: "Work Focus")
  let session = BlockedProfileSession(
    tag: "manual-start",
    blockedProfile: profile,
    forceStarted: false
  )
  session.startPause()

  return SessionDebugCard(session: session)
    .padding()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}

#Preview("Finished session") {
  let profile = BlockedProfiles(name: "Study Time")
  let session = BlockedProfileSession(
    tag: "scheduled",
    blockedProfile: profile,
    forceStarted: true
  )
  session.endSession()

  return SessionDebugCard(session: session)
    .padding()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}
