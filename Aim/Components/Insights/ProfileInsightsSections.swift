import SwiftUI

struct ProfileInsightsSections: View {
  @ObservedObject var weeklyViewModel: WeeklyInsightsUtil
  @ObservedObject var monthlyViewModel: MonthlyInsightsUtil
  @Binding var selectedWeekDay: WeeklyDayAggregate?
  @Binding var selectedMonthDay: MonthlyDayAggregate?

  let viewMode: InsightsViewMode
  let sessions: [BlockedProfileSession]
  let sessionsSectionTitle: String
  let showsSummary: Bool
  let totalFocusTime: TimeInterval
  let totalBreakTime: TimeInterval
  let profileId: UUID
  let onSelectSession: (BlockedProfileSession) -> Void
  let onDeleteSession: (BlockedProfileSession) -> Void

  var body: some View {
    if viewMode != .allSessions {
      Section {
        Group {
          if viewMode == .week {
            WeeklySessionChart(
              viewModel: weeklyViewModel, selectedDay: $selectedWeekDay, onDateSelected: nil
            )
          } else {
            MonthlySessionChart(
              viewModel: monthlyViewModel, selectedDay: $selectedMonthDay, onDateSelected: nil
            )
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .aimCard(padding: 16, radius: 22)
        .listRowInsets(EdgeInsets(top: 12, leading: 0, bottom: 0, trailing: 0))
        .listRowBackground(Color.clear)
      }
    }

    if !sessions.isEmpty {
      Section(sessionsSectionTitle) {
        ForEach(sessions) { session in
          Button {
            onSelectSession(session)
          } label: {
            SessionRow(session: session)
          }
          .buttonStyle(.plain)
          .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
              onDeleteSession(session)
            } label: {
              Label("Delete", systemImage: "trash")
            }
          }
        }
        .listRowBackground(AimPalette.inkRaised)
      }
    }

    if showsSummary {
      Section("Summary") {
        InsightsSummaryRow(
          icon: "clock.fill",
          label: "Time Focused",
          value: DateFormatters.formatDurationHoursMinutes(
            totalFocusTime)
        )

        InsightsSummaryRow(
          icon: "cup.and.saucer.fill",
          label: "Time on Break",
          value: DateFormatters.formatDurationHoursMinutes(
            totalBreakTime)
        )

        InsightsSummaryRow(
          icon: "tag.fill",
          label: "Profile ID",
          value: String(profileId.uuidString.prefix(8)) + "..."
        )
      }
      .listRowBackground(AimPalette.inkRaised)
    }
  }
}
