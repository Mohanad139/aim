import SwiftData
import SwiftUI

struct EmergencyView: View {
  @Environment(\.modelContext) private var context
  @Environment(\.dismiss) private var dismiss
  @Environment(\.scenePhase) private var scenePhase
  @EnvironmentObject var strategyManager: StrategyManager

  @State private var remainingUnblocks = 0
  @State private var resetPeriodInWeeks = 4
  @State private var nextResetDate: Date?
  @State private var isPerformingEmergencyUnblock = false

  var body: some View {
    EmergencyAccessContent(
      remainingUnblocks: remainingUnblocks,
      resetPeriodInWeeks: resetPeriodInWeeks,
      nextResetDate: nextResetDate,
      isPerformingEmergencyUnblock: isPerformingEmergencyUnblock,
      onResetPeriodChange: { weeks in
        strategyManager.setResetPeriodInWeeks(weeks)
        refreshStatus()
      },
      onUnblock: performEmergencyUnblock
    )
    .onAppear(perform: refreshStatus)
    .onChange(of: scenePhase) { _, phase in
      if phase == .active {
        refreshStatus()
      }
    }
  }

  private func refreshStatus() {
    strategyManager.checkAndResetEmergencyUnblocks()
    remainingUnblocks = strategyManager.getRemainingEmergencyUnblocks()
    resetPeriodInWeeks = strategyManager.getResetPeriodInWeeks()
    nextResetDate = strategyManager.getNextResetDate()
  }

  private func performEmergencyUnblock() {
    guard !isPerformingEmergencyUnblock else { return }
    refreshStatus()
    guard remainingUnblocks > 0 else { return }
    isPerformingEmergencyUnblock = true

    strategyManager.emergencyUnblock(context: context)
    dismiss()
  }
}

private struct EmergencyAccessContent: View {
  let remainingUnblocks: Int
  let resetPeriodInWeeks: Int
  let nextResetDate: Date?
  var isPerformingEmergencyUnblock = false
  var onResetPeriodChange: (Int) -> Void = { _ in }
  var onUnblock: () -> Void = {}

  @State private var confirmation: Confirmation?

  private enum Confirmation: Identifiable {
    case lastUnblock
    case changeInterval(Int)

    var id: String {
      switch self {
      case .lastUnblock: return "lastUnblock"
      case .changeInterval(let weeks): return "changeInterval-\(weeks)"
      }
    }
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        HStack(spacing: 12) {
          AimGlyph(systemName: "light.beacon.max", size: 44, tint: .red)

          Text("Emergency Unblocks")
            .font(.aimDisplay(22))
            .foregroundStyle(AimPalette.cream)
        }

        VStack(alignment: .leading, spacing: 20) {
          HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
              Text(remainingText)
                .font(.aimDisplay(18, weight: .semibold))
                .foregroundStyle(AimPalette.cream)

              resetDate
            }

            Spacer(minLength: 0)

            intervalMenu
              .fixedSize()
          }

          if remainingUnblocks > 0 {
            BreakGlassButton {
              unblockButton
            }
            .frame(height: 56)
          }
        }
        .aimCard()
      }
      .padding(.horizontal, 16)
      .padding(.top, 24)
      .padding(.bottom, 16)
    }
    .scrollContentBackground(.hidden)
    .aimBackground()
    .alert(item: $confirmation, content: confirmationAlert)
  }

  private var remainingText: String {
    switch remainingUnblocks {
    case 0: return "No unblocks available"
    case 1: return "1 unblock available"
    default: return "\(remainingUnblocks) unblocks available"
    }
  }

  private var unblockButton: some View {
    SessionPrimaryButton(
      title: "Use Emergency Unblock",
      systemImage: "light.beacon.max",
      tint: .red,
      isLoading: isPerformingEmergencyUnblock
    ) {
      if remainingUnblocks == 1 {
        confirmation = .lastUnblock
      } else {
        onUnblock()
      }
    }
    .lineLimit(1)
    .minimumScaleFactor(0.7)
    .accessibilityHint("Stops the session that's running.")
  }

  private var resetDate: some View {
    Group {
      if let nextResetDate {
        Text("Renews on \(nextResetDate, format: .dateTime.month(.abbreviated).day())")
      }
    }
    .font(.subheadline)
    .foregroundStyle(AimPalette.muted)
    .fixedSize(horizontal: false, vertical: true)
  }

  private var intervalMenu: some View {
    Menu {
      ForEach([2, 4, 6, 8], id: \.self) { weeks in
        Button {
          guard weeks != resetPeriodInWeeks else { return }
          confirmation = .changeInterval(weeks)
        } label: {
          if weeks == resetPeriodInWeeks {
            Label("Every \(weeks) weeks", systemImage: "checkmark")
          } else {
            Text("Every \(weeks) weeks")
          }
        }
      }
    } label: {
      HStack(spacing: 4) {
        Text("Every \(resetPeriodInWeeks) weeks")
        Image(systemName: "chevron.down")
          .font(.caption2.weight(.semibold))
      }
      .font(.subheadline.weight(.medium))
      .foregroundStyle(AimPalette.cream)
      .padding(.horizontal, 12)
      .padding(.vertical, 8)
      .background(AimPalette.inkHigh, in: Capsule())
      .overlay {
        Capsule()
          .strokeBorder(AimPalette.hairline)
      }
      .padding(.vertical, 4)
      .contentShape(Rectangle())
    }
    .tint(AimPalette.cream)
    .disabled(isPerformingEmergencyUnblock)
    .accessibilityLabel("How often unblocks renew")
    .accessibilityValue("Every \(resetPeriodInWeeks) weeks")
  }

  private func confirmationAlert(_ confirmation: Confirmation) -> Alert {
    switch confirmation {
    case .lastUnblock:
      let message =
        nextResetDate.map {
          "Your session ends, and unblocks renew on \($0.formatted(date: .abbreviated, time: .shortened))."
        } ?? "Your session ends, and this is your final emergency unblock."

      return Alert(
        title: Text("Spend your final unblock?"),
        message: Text(message),
        primaryButton: .destructive(Text("Unblock Anyway"), action: onUnblock),
        secondaryButton: .cancel(Text("Keep it"))
      )

    case .changeInterval(let weeks):
      return Alert(
        title: Text("Switch to every \(weeks) weeks?"),
        message: Text("The countdown starts over today."),
        primaryButton: .default(Text("Switch")) { onResetPeriodChange(weeks) },
        secondaryButton: .cancel()
      )
    }
  }
}

#Preview("Available") {
  EmergencyAccessContent(
    remainingUnblocks: 3, resetPeriodInWeeks: 4,
    nextResetDate: .now.addingTimeInterval(14 * 24 * 60 * 60)
  )
  .environmentObject(ThemeManager.shared)
}

#Preview("Final unblock") {
  EmergencyAccessContent(
    remainingUnblocks: 1, resetPeriodInWeeks: 4,
    nextResetDate: .now.addingTimeInterval(14 * 24 * 60 * 60)
  )
  .environmentObject(ThemeManager.shared)
}

#Preview("Empty") {
  EmergencyAccessContent(
    remainingUnblocks: 0, resetPeriodInWeeks: 4,
    nextResetDate: .now.addingTimeInterval(14 * 24 * 60 * 60)
  )
  .environmentObject(ThemeManager.shared)
}
