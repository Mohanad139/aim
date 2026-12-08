import SwiftUI

struct StrategyManagerDebugCard: View {
  @ObservedObject var strategyManager: StrategyManager

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      // Blocking Status
      Group {
        DebugRow(label: "Blocking", value: "\(strategyManager.isBlocking)")
        DebugRow(label: "Paused", value: "\(strategyManager.isPauseActive)")
        DebugRow(label: "On Break", value: "\(strategyManager.isBreakActive)")
        DebugRow(label: "Break Allowed", value: "\(strategyManager.isBreakAvailable)")
      }

      Divider()

      // Timer Info
      Group {
        DebugRow(
          label: "Time Elapsed",
          value: DateFormatters.formatDuration(strategyManager.elapsedTime)
        )
        DebugRow(label: "Timer Running", value: "\(strategyManager.timer != nil)")
      }

      Divider()

      // UI State
      Group {
        DebugRow(
          label: "Custom Start View Shown",
          value: "\(strategyManager.showCustomStrategyView)"
        )
        DebugRow(label: "Last Error", value: strategyManager.errorMessage ?? "nil")
      }

      Divider()

      // Emergency Unblocks
      DebugRow(
        label: "Emergency Unblocks Left",
        value: "\(strategyManager.getRemainingEmergencyUnblocks())"
      )

      Divider()

      // Available Strategies
      VStack(alignment: .leading, spacing: 4) {
        Text("Start Methods:")
          .font(.caption)
          .foregroundColor(.secondary)

        ForEach(Array(StrategyManager.availableStrategies.enumerated()), id: \.offset) {
          _, strategy in
          Text("- \(strategy.getIdentifier())")
            .font(.caption)
            .foregroundColor(.primary)
        }
      }
    }
  }
}

#Preview {
  let strategyManager = StrategyManager.shared

  return StrategyManagerDebugCard(strategyManager: strategyManager)
    .padding()
}

#Preview("Session running") {
  let strategyManager = StrategyManager.shared
  strategyManager.elapsedTime = 3665  // 1 hour, 1 minute, 5 seconds

  return StrategyManagerDebugCard(strategyManager: strategyManager)
    .padding()
}

#Preview("With Error") {
  let strategyManager = StrategyManager.shared
  strategyManager.errorMessage = "Couldn't read the NFC tag"

  return StrategyManagerDebugCard(strategyManager: strategyManager)
    .padding()
}
