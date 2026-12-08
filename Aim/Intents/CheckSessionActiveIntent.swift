import AppIntents
import SwiftData

struct CheckSessionActiveIntent: AppIntent {
  @Dependency(key: "ModelContainer")
  private var modelContainer: ModelContainer

  @MainActor
  private var modelContext: ModelContext {
    return modelContainer.mainContext
  }

  static var title: LocalizedStringResource = "Is an Aim Session Running"
  static var description = IntentDescription(
    "Returns true when any Aim session is running, false when none is. Handy in automations."
  )

  static var openAppWhenRun: Bool = false

  @MainActor
  func perform() async throws -> some IntentResult & ReturnsValue<Bool> & ProvidesDialog {
    let strategyManager = StrategyManager.shared

    // Load the active session (this syncs scheduled sessions)
    strategyManager.loadActiveSession(context: modelContext)

    // Check if there's an active blocking session that is NOT on a break
    let isActive = strategyManager.isBlocking && !strategyManager.isBreakActive

    let dialogMessage =
      isActive
      ? "An Aim session is running."
      : "No Aim session is running."

    return .result(
      value: isActive,
      dialog: .init(stringLiteral: dialogMessage)
    )
  }
}
