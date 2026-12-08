import SwiftUI

struct PauseDurationView: View {
  @EnvironmentObject var themeManager: ThemeManager
  @Environment(\.dismiss) private var dismiss

  let profileName: String
  var title: String = "Pause Length"
  var description: String? = nil
  let actionTitle: String
  let onDurationSelected: (Int) -> Void

  // State for slider-based duration selection
  @State private var durationMinutes: Double
  @State private var isSliding = false

  // Constants - max 1 hour for pause duration
  private let minMinutes: Double = 5
  private let maxMinutes: Double = 60
  private let smallIncrement: Double = 5

  // Common snap points (in minutes)
  private let snapPoints: [Double] = [5, 10, 15, 20, 30, 45, 60]
  private let snapThreshold: Double = 3  // How close to snap (in minutes)

  init(
    profileName: String,
    title: String = "Pause Length",
    description: String? = nil,
    initialDurationMinutes: Int = StrategyPauseTimerData.defaultPauseDurationInMinutes,
    actionTitle: String = "Lock In",
    onDurationSelected: @escaping (Int) -> Void
  ) {
    self.profileName = profileName
    self.title = title
    self.description = description
    self.actionTitle = actionTitle
    self.onDurationSelected = onDurationSelected
    _durationMinutes = State(initialValue: Double(initialDurationMinutes))
  }

  var body: some View {
    ContentSizedSheetScrollView {
      VStack(spacing: 28) {
        // Header
        VStack(alignment: .leading, spacing: 12) {
          AimGlyph(systemName: "pause", size: 44)

          Text(title)
            .font(.aimDisplay(24))
            .foregroundStyle(AimPalette.cream)

          Text(
            description ?? "Choose how long apps stay open when you pause \(profileName)."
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
        Text("unblocked time")
          .font(.subheadline)
          .foregroundStyle(AimPalette.muted)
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
            Text("5m")
              .font(.caption2)
              .foregroundStyle(AimPalette.faint)
            Spacer()
            Text("1h")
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

  private func handleConfirm() {
    onDurationSelected(Int(durationMinutes))
    dismiss()
  }
}

struct PauseDurationPreviewSheetHost: View {
  @State private var show: Bool = true

  var body: some View {
    Color.clear
      .sheet(isPresented: $show) {
        PauseDurationView(
          profileName: "Work Focus",
          onDurationSelected: { minutes in
            print("Selected pause duration: \(minutes) minutes")
          }
        )
        .contentSizedSheetPresentation()
        .environmentObject(ThemeManager())
      }
  }
}

#Preview {
  PauseDurationPreviewSheetHost()
}
