import AppIntents
import SwiftData

struct GetActiveSessionInfoIntent: AppIntent {
  @Dependency(key: "ModelContainer")
  private var modelContainer: ModelContainer

  @MainActor
  private var modelContext: ModelContext {
    return modelContainer.mainContext
  }

  static var title: LocalizedStringResource = "Get Current Aim Session"
  static var description = IntentDescription(
    "Returns the running Aim session's profile name, when it began, and when it ends if it has an end time."
  )

  static var openAppWhenRun: Bool = false

  @MainActor
  func perform() async throws
    -> some IntentResult & ReturnsValue<ActiveSessionInfoEntity?> & ProvidesDialog
  {
    let strategyManager = StrategyManager.shared
    strategyManager.loadActiveSession(context: modelContext)

    guard let activeSession = strategyManager.activeSession, activeSession.isActive else {
      return .result(
        value: Optional<ActiveSessionInfoEntity>.none,
        dialog: "No Aim session is running."
      )
    }

    let sessionInfo = ActiveSessionInfoEntity(session: activeSession)
    return .result(
      value: Optional(sessionInfo),
      dialog: "\(activeSession.blockedProfile.name) is running."
    )
  }
}
