import SwiftUI
import UIKit

struct HomeProfileLauncher: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let activeProfile: BlockedProfiles?
  let displayTime: TimeInterval
  var isBreakActive = false
  var isPauseActive = false
  let onStartTapped: () -> Void
  var onActiveTapped: () -> Void = {}

  private let activeButtonHeight: CGFloat = 88

  var body: some View {
    Group {
      if let activeProfile {
        activeProfileButton(activeProfile)
      } else {
        inactiveLauncherButtons
      }
    }
    .padding(.horizontal, 16)
    .padding(.top, 8)
  }

  private var inactiveLauncherButtons: some View {
    SessionPrimaryButton(
      title: "Start",
      systemImage: "scope",
      accessibilityLabel: "Choose a profile to start",
      haptic: false,
      action: startTapped
    )
  }

  private func activeProfileButton(_ profile: BlockedProfiles) -> some View {
    Button(action: activeTapped) {
      ProfileSummaryRow(
        profile: profile,
        isActive: true,
        metadata: .appsAndDomains,
        showsStatusLine: true,
        layout: .compact
      ) {
        activeAccessory
      }
      .padding(.horizontal, 4)
      .frame(maxWidth: .infinity)
      .frame(height: activeButtonHeight - 32)
      .aimCard(highlighted: true)
      .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
    .buttonStyle(SessionPressStyle())
    .foregroundStyle(AimPalette.cream)
    .accessibilityLabel(activeAccessibilityLabel(for: profile))
  }

  @ViewBuilder
  private var activeAccessory: some View {
    if let activeStateTitle, let activeStateSymbol {
      HStack(spacing: 6) {
        AimGlyph(systemName: activeStateSymbol, size: 28)

        Text(activeStateTitle)
          .font(.headline)
          .fontWeight(.semibold)
          .lineLimit(1)
          .minimumScaleFactor(0.72)
      }
    } else {
      Text(DateFormatters.formatDurationClock(displayTime))
        .font(.aimDisplay(20, weight: .semibold))
        .monospacedDigit()
        .foregroundStyle(themeManager.themeColor)
        .lineLimit(1)
        .minimumScaleFactor(0.72)
        .contentTransition(.numericText())
        .animation(.default, value: displayTime)
    }
  }

  private var activeStateTitle: String? {
    if isPauseActive {
      return "Paused"
    }
    if isBreakActive {
      return "On Break"
    }
    return nil
  }

  private var activeStateSymbol: String? {
    if isPauseActive {
      return "pause"
    }
    if isBreakActive {
      return "cup.and.saucer"
    }
    return nil
  }

  private func startTapped() {
    UIImpactFeedbackGenerator(style: .light).impactOccurred()
    onStartTapped()
  }

  private func activeTapped() {
    UIImpactFeedbackGenerator(style: .light).impactOccurred()
    onActiveTapped()
  }

  private func activeAccessibilityLabel(for profile: BlockedProfiles) -> String {
    if let activeStateTitle {
      return "\(profile.name), \(activeStateTitle)"
    }
    return "\(profile.name) is running"
  }
}

#Preview("Inactive") {
  VStack {
    Spacer()
    HomeProfileLauncher(
      activeProfile: nil,
      displayTime: 0,
      onStartTapped: {}
    )
  }
  .aimBackground()
  .environmentObject(ThemeManager.shared)
}

#Preview("Active") {
  VStack {
    Spacer()
    HomeProfileLauncher(
      activeProfile: BlockedProfiles(
        name: "Work Focus",
        blockingStrategyId: ManualBlockingStrategy.id,
        enableLiveActivity: true,
        reminderTimeInSeconds: 3600,
        enableBreaks: true,
        domains: ["example.com", "social.example"]
      ),
      displayTime: 3665,
      onStartTapped: {}
    )
  }
  .aimBackground()
  .environmentObject(ThemeManager.shared)
}

#Preview("Paused") {
  VStack {
    Spacer()
    HomeProfileLauncher(
      activeProfile: BlockedProfiles(
        name: "Work Focus",
        blockingStrategyId: NFCPauseTimerBlockingStrategy.id,
        enableLiveActivity: true,
        reminderTimeInSeconds: 3600,
        enableBreaks: true,
        domains: ["example.com", "social.example"]
      ),
      displayTime: 900,
      isPauseActive: true,
      onStartTapped: {}
    )
  }
  .aimBackground()
  .environmentObject(ThemeManager.shared)
}
