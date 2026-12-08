import SwiftUI

struct TimerDurationView: View {
  @EnvironmentObject var themeManager: ThemeManager
  @Environment(\.dismiss) private var dismiss

  let profileName: String
  let actionTitle: String
  let onDurationSelected: (StrategyTimerData) -> Void

  // State for slider-based duration selection
  @State private var durationMinutes: Double
  @State private var isSliding = false
  @State private var hideStopButton: Bool

  // Constants
  private let minMinutes: Double = 15
  private let maxMinutes: Double = 1439  // 23h 59m
  private let smallIncrement: Double = 5
  private let largeIncrement: Double = 15

  // Common snap points (in minutes)
  private let snapPoints: [Double] = [15, 30, 45, 60, 90, 120, 180, 240, 360, 480, 720, 1440]
  private let snapThreshold: Double = 10  // How close to snap (in minutes)

  init(
    profileName: String,
    initialConfiguration: StrategyTimerData = .defaultConfiguration,
    actionTitle: String = "Set Timer",
    onDurationSelected: @escaping (StrategyTimerData) -> Void
  ) {
    self.profileName = profileName
    self.actionTitle = actionTitle
    self.onDurationSelected = onDurationSelected
    _durationMinutes = State(initialValue: Double(initialConfiguration.durationInMinutes))
    _hideStopButton = State(initialValue: initialConfiguration.hideStopButton)
  }

  var body: some View {
    ContentSizedSheetScrollView {
      VStack(spacing: 28) {
        // Header
        VStack(alignment: .leading, spacing: 12) {
          AimGlyph(systemName: "timer", size: 44)

          Text("Session Timer")
            .font(.aimDisplay(24))
            .foregroundStyle(AimPalette.cream)

          Text(
            "Choose how long \(profileName) runs."
          )
          .font(.callout)
          .foregroundStyle(AimPalette.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 16)

        // Large time display
        timeDisplay

        // Slider with +/- buttons
        sliderControls

        // Hide stop button toggle
        hideStopButtonToggle

        // Confirm button
        SessionPrimaryButton(title: actionTitle, systemImage: "checkmark") {
          handleConfirm()
        }
      }
      .padding(24)
    }
    .aimBackground()
  }

  private var timeDisplay: some View {
    ZStack {
      ReticleArcs()
        .stroke(AimPalette.inkHigh, style: StrokeStyle(lineWidth: 10, lineCap: .round))
      ReticleArcs(fill: (durationMinutes - minMinutes) / (maxMinutes - minMinutes) * 0.9 + 0.1)
        .stroke(themeManager.themeColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: durationMinutes)

      VStack(spacing: 4) {
        Text(formattedDuration)
          .font(.aimDisplay(40, weight: .semibold))
          .monospacedDigit()
          .foregroundStyle(AimPalette.cream)
          .lineLimit(1)
          .minimumScaleFactor(0.5)
          .contentTransition(.numericText())
          .animation(.spring(response: 0.3, dampingFraction: 0.8), value: durationMinutes)
      }
      .padding(.horizontal, 44)
    }
    .frame(width: 220, height: 220)
    .frame(maxWidth: .infinity)
  }

  private var sliderControls: some View {
    VStack(spacing: 16) {
      // +/- buttons with slider
      HStack(spacing: 16) {
        // Decrement button
        Button {
          decrementDuration()
        } label: {
          Image(systemName: "minus.circle.fill")
            .font(.system(size: 32))
            .foregroundColor(durationMinutes > minMinutes ? themeManager.themeColor : AimPalette.faint)
        }
        .disabled(durationMinutes <= minMinutes)
        .scaleEffect(durationMinutes <= minMinutes ? 0.9 : 1.0)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: durationMinutes)

        // Slider
        VStack(spacing: 8) {
          Slider(
            value: $durationMinutes,
            in: minMinutes...maxMinutes,
            step: 5,
            onEditingChanged: { editing in
              isSliding = editing
              if !editing {
                snapToNearestPreset()
              }
            }
          )
          .tint(themeManager.themeColor)
          .sensoryFeedback(.selection, trigger: durationMinutes)

          // Min/Max labels
          HStack {
            Text("15m")
              .font(.caption2)
              .foregroundStyle(AimPalette.faint)
            Spacer()
            Text("24h")
              .font(.caption2)
              .foregroundStyle(AimPalette.faint)
          }
        }

        // Increment button
        Button {
          incrementDuration()
        } label: {
          Image(systemName: "plus.circle.fill")
            .font(.system(size: 32))
            .foregroundColor(durationMinutes < maxMinutes ? themeManager.themeColor : AimPalette.faint)
        }
        .disabled(durationMinutes >= maxMinutes)
        .scaleEffect(durationMinutes >= maxMinutes ? 0.9 : 1.0)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: durationMinutes)
      }
    }
  }

  // MARK: - Helper Functions

  private var formattedDuration: String {
    let totalMinutes = Int(durationMinutes)
    let hours = totalMinutes / 60
    let minutes = totalMinutes % 60

    if hours == 0 {
      return "\(minutes)m"
    } else if minutes == 0 {
      return "\(hours)h"
    } else {
      return "\(hours)h \(minutes)m"
    }
  }

  private var descriptiveText: String {
    let totalMinutes = Int(durationMinutes)
    let hours = totalMinutes / 60
    let minutes = totalMinutes % 60

    if hours == 0 {
      return "\(minutes) minutes"
    } else if minutes == 0 {
      return hours == 1 ? "1 hour" : "\(hours) hours"
    } else {
      let hourText = hours == 1 ? "hour" : "hours"
      let minuteText = minutes == 1 ? "minute" : "minutes"
      return "\(hours) \(hourText), \(minutes) \(minuteText)"
    }
  }

  private func incrementDuration() {
    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
      durationMinutes = min(durationMinutes + smallIncrement, maxMinutes)
    }
  }

  private func decrementDuration() {
    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
      durationMinutes = max(durationMinutes - smallIncrement, minMinutes)
    }
  }

  private func snapToNearestPreset() {
    // Find the closest snap point
    if let closest = snapPoints.min(by: { abs($0 - durationMinutes) < abs($1 - durationMinutes) }) {
      let distance = abs(closest - durationMinutes)
      if distance <= snapThreshold {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
          durationMinutes = closest
        }
      }
    }
  }

  private var hideStopButtonToggle: some View {
    Toggle(isOn: $hideStopButton) {
      VStack(alignment: .leading, spacing: 2) {
        Text("Lock the Stop Button")
          .font(.body)
          .fontWeight(.medium)
          .foregroundStyle(AimPalette.cream)

        Text("You can't end a timer session before time is up")
          .font(.caption)
          .foregroundStyle(AimPalette.muted)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
    .tint(themeManager.themeColor)
    .aimCard(padding: 14, radius: 18)
  }

  private func handleConfirm() {
    let data = StrategyTimerData(
      durationInMinutes: Int(durationMinutes), hideStopButton: hideStopButton
    )
    onDurationSelected(data)
    dismiss()
  }
}

struct TimerDurationPreviewSheetHost: View {
  @State private var show: Bool = true

  var body: some View {
    Color.clear
      .sheet(isPresented: $show) {
        TimerDurationView(
          profileName: "Work Focus",
          onDurationSelected: { timerData in
            print("Selected duration: \(timerData.durationInMinutes) minutes")
          }
        )
        .contentSizedSheetPresentation()
        .environmentObject(ThemeManager())
      }
  }
}

#Preview {
  TimerDurationPreviewSheetHost()
}
