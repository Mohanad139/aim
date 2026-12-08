import SwiftUI
import WidgetKit

#Preview("Small · Week", as: .systemSmall) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry()
}

#Preview("Medium · Week", as: .systemMedium) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry()
}

#Preview("Medium · Month", as: .systemMedium) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry(period: .month)
}

#Preview("Circle · No session", as: .accessoryCircular) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry()
}

#Preview("Circle · Countdown", as: .accessoryCircular) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry(
    activeSession: WidgetPreviewData.session(focusedFor: 20 * 60, remaining: 40 * 60))
}

#Preview("Small · Countdown", as: .systemSmall) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry(
    activeSession: WidgetPreviewData.session(focusedFor: 15 * 60, remaining: 45 * 60))
}

#Preview("Inline · Countdown", as: .accessoryInline) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry(
    activeSession: WidgetPreviewData.session(focusedFor: 15 * 60, remaining: 45 * 60))
}

#Preview("Circle · Past end", as: .accessoryCircular) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry(
    activeSession: WidgetPreviewData.session(focusedFor: 61 * 60, remaining: -60))
}

#Preview("Circle · No end time", as: .accessoryCircular) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry(
    activeSession: WidgetPreviewData.session(focusedFor: 75 * 60, remaining: nil))
}

#Preview("Circle · On break", as: .accessoryCircular) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry(
    activeSession: WidgetPreviewData.session(focusedFor: 30 * 60, remaining: nil, isOnBreak: true))
}

#Preview("Circle · Break timer", as: .accessoryCircular) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry(
    activeSession: WidgetPreviewData.session(
      focusedFor: 30 * 60, remaining: nil, isOnBreak: true, breakOrPauseRemaining: 10 * 60))
}

#Preview("Circle · Pause timer", as: .accessoryCircular) {
  ProfileControlWidget()
} timeline: {
  WidgetPreviewData.entry(
    activeSession: WidgetPreviewData.session(
      focusedFor: 30 * 60, remaining: nil, isPaused: true, breakOrPauseRemaining: 10 * 60))
}
