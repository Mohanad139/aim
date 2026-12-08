import AppIntents
import SwiftData

struct PauseActiveSessionIntent: AppIntent {
  @Dependency(key: "ModelContainer")
  private var modelContainer: ModelContainer

  @MainActor
  private var modelContext: ModelContext {
    return modelContainer.mainContext
  }

  static var title: LocalizedStringResource = "Pause Current Aim Session"
  static var description = IntentDescription(
    "Pauses the running Aim session, if its strategy allows pauses."
  )

  static var openAppWhenRun: Bool = false

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    let profileName = try StrategyManager.shared.pauseActiveSessionFromBackground(
      context: modelContext
    )

    return .result(dialog: "\(profileName) is paused.")
  }
}
