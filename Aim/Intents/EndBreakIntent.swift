import AppIntents
import SwiftData

struct EndBreakIntent: AppIntent {
  @Dependency(key: "ModelContainer")
  private var modelContainer: ModelContainer

  static var title: LocalizedStringResource = "Finish Aim Break"
  static var description = IntentDescription(
    "Finishes your Aim break and turns blocking back on. If multiple breaks are on, leftover break time stays saved. Without a break running, nothing happens."
  )
  static var openAppWhenRun: Bool = false

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    guard
      let profileName = try StrategyManager.shared.endBreakFromBackground(
        context: modelContainer.mainContext
      )
    else {
      return .result(dialog: "You're not on an Aim break.")
    }

    return .result(dialog: "Break over. \(profileName) is back on.")
  }
}
