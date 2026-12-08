import SwiftData
import SwiftUI

struct SessionDetailsView: View {
  @Environment(\.dismiss) private var dismiss

  let session: BlockedProfileSession

  var body: some View {
    NavigationStack {
      Form {
        SessionInfoSection(session: session)
        TimingSection(session: session)

        if session.totalBreakDuration > 0 {
          BreakSection(session: session)
        }

        if session.pauseStartTime != nil && session.pauseEndTime != nil {
          PauseSection(session: session)
        }
      }
      .scrollContentBackground(.hidden)
      .aimBackground()
      .navigationTitle("About This Session")
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(action: { dismiss() }) {
            Image(systemName: "xmark")
              .foregroundStyle(AimPalette.cream)
          }
          .accessibilityLabel("Close")
        }
      }
    }
  }
}

// MARK: - Session Info Section

private struct SessionInfoSection: View {
  let session: BlockedProfileSession

  var body: some View {
    Section("Overview") {
      InfoRow(label: "Tag", value: session.tag)
      InfoRow(label: "Profile", value: session.blockedProfile.name)
      InfoRow(label: "Forced Start", value: session.forceStarted ? "Yes" : "No")
    }
  }
}

// MARK: - Timing Section

private struct TimingSection: View {
  let session: BlockedProfileSession

  var body: some View {
    Section("Timing") {
      InfoRow(
        label: "Started",
        value: DateFormatters.formatDate(session.startTime)
      )

      if let endTime = session.endTime {
        InfoRow(
          label: "Ended",
          value: DateFormatters.formatDate(endTime)
        )
      } else {
        InfoRow(label: "Ended", value: "In Progress")
      }

      InfoRow(
        label: "Duration",
        value: DateFormatters.formatDurationHoursMinutes(session.duration)
      )
    }
  }
}

// MARK: - Break Section

private struct BreakSection: View {
  let session: BlockedProfileSession

  var body: some View {
    Section("Break") {
      if let breakStartTime = session.breakStartTime {
        InfoRow(
          label: "Started",
          value: DateFormatters.formatDate(breakStartTime)
        )
      }

      if let breakEndTime = session.breakEndTime {
        InfoRow(
          label: "Ended",
          value: DateFormatters.formatDate(breakEndTime)
        )
      }

      if session.totalBreakDuration > 0 {
        InfoRow(
          label: "Break Length",
          value: "\(Int(session.totalBreakDuration / 60)) min"
        )
      }
    }
  }
}

// MARK: - Pause Section

private struct PauseSection: View {
  let session: BlockedProfileSession

  var pauseDuration: TimeInterval? {
    guard let pauseStartTime = session.pauseStartTime,
      let pauseEndTime = session.pauseEndTime
    else {
      return nil
    }
    return pauseEndTime.timeIntervalSince(pauseStartTime)
  }

  var body: some View {
    Section("Pause") {
      if let pauseStartTime = session.pauseStartTime {
        InfoRow(
          label: "Started",
          value: DateFormatters.formatDate(pauseStartTime)
        )
      }

      if let pauseEndTime = session.pauseEndTime {
        InfoRow(
          label: "Ended",
          value: DateFormatters.formatDate(pauseEndTime)
        )
      }

      if let pauseDuration = pauseDuration {
        InfoRow(
          label: "Duration",
          value: DateFormatters.formatDurationShort(pauseDuration)
        )
      }
    }
  }
}

// MARK: - Info Row Component

private struct InfoRow: View {
  let label: String
  let value: String

  var body: some View {
    HStack {
      Text(label)
        .foregroundStyle(AimPalette.cream)
      Spacer()
      Text(value)
        .foregroundStyle(AimPalette.muted)
        .monospacedDigit()
    }
    .listRowBackground(AimPalette.inkRaised)
  }
}

// MARK: - Previews

#Preview("Running session") {
  struct PreviewWrapper: View {
    let profile: BlockedProfiles
    let session: BlockedProfileSession

    init() {
      let profile = BlockedProfiles(name: "Work Focus")
      let session = BlockedProfileSession(
        tag: "Early Start",
        blockedProfile: profile,
        forceStarted: false
      )
      self.profile = profile
      self.session = session
    }

    var body: some View {
      SessionDetailsView(session: session)
    }
  }

  return PreviewWrapper()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}

#Preview("Running session, on break") {
  struct PreviewWrapper: View {
    let profile: BlockedProfiles
    let session: BlockedProfileSession

    init() {
      let profile = BlockedProfiles(
        name: "Deep Work",
        enableBreaks: true
      )
      let session = BlockedProfileSession(
        tag: "Focus Time",
        blockedProfile: profile,
        forceStarted: false
      )
      session.startBreak()
      self.profile = profile
      self.session = session
    }

    var body: some View {
      SessionDetailsView(session: session)
    }
  }

  return PreviewWrapper()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}

#Preview("Finished session, break and pause") {
  struct PreviewWrapper: View {
    let profile: BlockedProfiles
    let session: BlockedProfileSession

    init() {
      let profile = BlockedProfiles(
        name: "Exam Week",
        enableBreaks: true
      )
      let session = BlockedProfileSession(
        tag: "Exam Prep",
        blockedProfile: profile,
        forceStarted: true
      )

      // Simulate a completed session
      session.endTime = Date().addingTimeInterval(-3600)

      // Add a break
      session.breakStartTime = Date().addingTimeInterval(-2700)
      session.breakEndTime = Date().addingTimeInterval(-2400)

      // Add a pause
      session.pauseStartTime = Date().addingTimeInterval(-1800)
      session.pauseEndTime = Date().addingTimeInterval(-1500)

      self.profile = profile
      self.session = session
    }

    var body: some View {
      SessionDetailsView(session: session)
    }
  }

  return PreviewWrapper()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self])
}
