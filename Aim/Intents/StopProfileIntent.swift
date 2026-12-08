import AppIntents
import SwiftData

struct StopProfileIntent: AppIntent {
  @Dependency(key: "ModelContainer")
  private var modelContainer: ModelContainer

  @MainActor
  private var modelContext: ModelContext {
    return modelContainer.mainContext
  }

  @Parameter(title: "Profile") var profile: BlockedProfileEntity

  static var title: LocalizedStringResource = "Turn Off Aim Profile"

  static var parameterSummary: some ParameterSummary {
    Summary("Turn off \(\.$profile)")
  }

  static var description = IntentDescription(
    "Turns off an Aim profile and unblocks its apps."
  )

  @MainActor
  func perform() async throws -> some IntentResult {
    let strategyManager = StrategyManager.shared

    strategyManager
      .stopSessionFromBackground(
        profile.id,
        context: modelContext
      )

    if let errorMessage = strategyManager.errorMessage {
      throw AimControlError.actionFailed(errorMessage)
    }

    return .result()
  }
}
