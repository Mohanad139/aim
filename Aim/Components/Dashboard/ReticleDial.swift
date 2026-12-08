import SwiftUI
import UIKit

/// Home hero. Idle: a dim reticle you tap to lock in. Running: the arcs light up in the
/// theme color, turn slowly, and the session clock sits inside the ring.
struct ReticleDial: View {
  @EnvironmentObject private var themeManager: ThemeManager
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  let activeProfile: BlockedProfiles?
  let displayTime: TimeInterval
  var isBreakActive = false
  var isPauseActive = false
  let onStartTapped: () -> Void
  var onActiveTapped: () -> Void = {}

  @State private var pressed = false

  private var isRunning: Bool { activeProfile != nil }

  private var stateTitle: String? {
    if isPauseActive { return "Paused" }
    if isBreakActive { return "On Break" }
    return nil
  }

  var body: some View {
    VStack(spacing: 18) {
      Button(action: tapped) {
        ZStack {
          Circle()
            .fill(
              RadialGradient(
                colors: [
                  themeManager.themeColor.opacity(isRunning ? 0.22 : 0.06), .clear,
                ],
                center: .center, startRadius: 10, endRadius: 170)
            )

          ReticleArcs()
            .stroke(
              isRunning ? themeManager.themeColor : AimPalette.faint,
              style: StrokeStyle(lineWidth: 14, lineCap: .round)
            )
            .padding(18)
            .aimSlowSpin(isRunning)

          Circle()
            .strokeBorder(AimPalette.hairline, lineWidth: 1)
            .padding(54)

          centerContent
        }
        .frame(width: 260, height: 260)
        .scaleEffect(pressed ? 0.96 : 1)
        .contentShape(Circle())
      }
      .buttonStyle(.plain)
      .simultaneousGesture(
        DragGesture(minimumDistance: 0)
          .onChanged { _ in withAnimation(.easeOut(duration: 0.12)) { pressed = true } }
          .onEnded { _ in withAnimation(.spring(duration: 0.3)) { pressed = false } }
      )
      .accessibilityLabel(accessibilityLabel)

      caption
    }
    .frame(maxWidth: .infinity)
  }

  @ViewBuilder
  private var centerContent: some View {
    if isRunning {
      VStack(spacing: 6) {
        if let stateTitle {
          Text(stateTitle)
            .font(.aimDisplay(26))
            .foregroundStyle(AimPalette.cream)
        } else {
          Text(DateFormatters.formatDurationClock(displayTime))
            .font(.aimDisplay(30, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(AimPalette.cream)
            .contentTransition(.numericText())
            .animation(.default, value: displayTime)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        Text("LOCKED IN")
          .font(.aimEyebrow)
          .tracking(1.4)
          .foregroundStyle(themeManager.themeColor)
      }
      .padding(.horizontal, 60)
    } else {
      VStack(spacing: 10) {
        Circle()
          .fill(themeManager.themeColor)
          .frame(width: 26, height: 26)
          .shadow(color: themeManager.themeColor.opacity(0.6), radius: 12)
        Text("Lock in")
          .font(.aimDisplay(20, weight: .semibold))
          .foregroundStyle(AimPalette.cream)
      }
    }
  }

  @ViewBuilder
  private var caption: some View {
    if let activeProfile {
      VStack(spacing: 4) {
        Text(activeProfile.name)
          .font(.headline)
          .foregroundStyle(AimPalette.cream)
        Text("Tap the dial for session controls")
          .font(.footnote)
          .foregroundStyle(AimPalette.muted)
      }
    } else {
      Text("Tap the dial and pick a profile")
        .font(.footnote)
        .foregroundStyle(AimPalette.muted)
    }
  }

  private var accessibilityLabel: String {
    guard let activeProfile else { return "Choose a profile to start" }
    if let stateTitle { return "\(activeProfile.name), \(stateTitle)" }
    return "\(activeProfile.name) is running"
  }

  private func tapped() {
    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    if isRunning { onActiveTapped() } else { onStartTapped() }
  }
}

/// Seven bars for the last seven days of focus time, across all profiles.
struct WeekFocusStrip: View {
  @EnvironmentObject private var themeManager: ThemeManager
  let sessions: [BlockedProfileSession]
  var onTapped: () -> Void = {}

  private struct Day: Identifiable {
    let id: Date
    let label: String
    let seconds: TimeInterval
  }

  @State private var cachedDays: [Day] = []

  private func computeDays() -> [Day] {
    let cal = Calendar.current
    let today = cal.startOfDay(for: Date())
    let symbols = cal.veryShortWeekdaySymbols
    return (0..<7).reversed().compactMap { offset -> Day? in
      guard let start = cal.date(byAdding: .day, value: -offset, to: today),
        let end = cal.date(byAdding: .day, value: 1, to: start)
      else { return nil }
      let total = sessions.reduce(0.0) { sum, s in
        let sEnd = s.endTime ?? Date()
        let overlap = min(sEnd, end).timeIntervalSince(max(s.startTime, start))
        return sum + max(0, overlap)
      }
      let weekday = cal.component(.weekday, from: start)
      return Day(id: start, label: symbols[weekday - 1], seconds: total)
    }
  }

  var body: some View {
    let data = cachedDays
    let peak = max(data.map(\.seconds).max() ?? 0, 1)
    let total = data.reduce(0) { $0 + $1.seconds }

    Button(action: onTapped) {
      VStack(alignment: .leading, spacing: 14) {
        HStack(alignment: .firstTextBaseline) {
          AimEyebrow("Last 7 days")
          Spacer()
          Text(DateFormatters.formatDurationClock(total).isEmpty ? "0h" : hoursText(total))
            .font(.aimDisplay(18, weight: .semibold))
            .foregroundStyle(AimPalette.cream)
        }
        HStack(alignment: .bottom, spacing: 8) {
          ForEach(data) { day in
            VStack(spacing: 6) {
              Capsule()
                .fill(day.seconds > 0 ? themeManager.themeColor : AimPalette.inkHigh)
                .frame(height: max(6, 54 * day.seconds / peak))
              Text(day.label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(
                  Calendar.current.isDateInToday(day.id) ? AimPalette.cream : AimPalette.faint)
            }
            .frame(maxWidth: .infinity)
          }
        }
        .frame(height: 74, alignment: .bottom)
      }
      .aimCard()
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Focus time in the last 7 days: \(hoursText(total))")
    // Totals are summed once per data change, not on every timer tick of the home screen.
    .onAppear { cachedDays = computeDays() }
    .onChange(of: sessions.count) { _, _ in cachedDays = computeDays() }
    .onChange(of: sessions.last?.endTime) { _, _ in cachedDays = computeDays() }
  }

  private func hoursText(_ seconds: TimeInterval) -> String {
    let minutes = Int(seconds / 60)
    if minutes < 60 { return "\(minutes)m" }
    return "\(minutes / 60)h \(minutes % 60)m"
  }
}
