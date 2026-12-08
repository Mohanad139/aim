import AppIntents
import SwiftData

struct StartBreakIntent: AppIntent {
  @Dependency(key: "ModelContainer")
  private var modelContainer: ModelContainer

  static var title: LocalizedStringResource = "Take Aim Break"
  static var description = IntentDescription(
    "Takes a break from the running Aim session, using whatever break time is left. The profile needs breaks turned on."
  )
  static var openAppWhenRun: Bool = false

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    let result = try StrategyManager.shared.startBreakFromBackground(
      context: modelContainer.mainContext
    )

    if result.didChange {
      return .result(dialog: "You're on a break from \(result.profileName).")
    }
    return .result(dialog: "\(result.profileName) is on a break already.")
  }
}
