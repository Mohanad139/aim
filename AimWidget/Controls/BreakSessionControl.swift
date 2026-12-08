import AppIntents
import SwiftUI
import WidgetKit

struct BreakSessionControl: ControlWidget {
  var body: some ControlWidgetConfiguration {
    StaticControlConfiguration(
      kind: "AimBreakSessionControl", provider: BreakSessionControlProvider()
    ) { state in
      ControlWidgetToggle(
        "Aim Break", isOn: state.isBreakActive,
        action: BreakControlIntent(sessionID: state.session?.id ?? "")
      ) { isOnBreak in
        Label(
          isOnBreak ? "On Break" : (state.session == nil ? "No Session" : "Start Break"),
          systemImage: "cup.and.saucer.fill"
        )
        .controlWidgetActionHint(isOnBreak ? "End break" : "Start break")
      }
      .tint(ThemeManager.shared.themeColor)
    }
    .displayName("Aim Break")
    .description("Begin or finish a break in the running session, drawing on the breaks it has left.")
  }
}

struct BreakSessionControlProvider: ControlValueProvider {
  var previewValue: AimControlState { AimControlState(session: nil) }

  func currentValue() async throws -> AimControlState {
    AimControlState(session: SharedData.getActiveSharedSession())
  }
}
