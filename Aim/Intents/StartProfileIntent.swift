import AppIntents
import SwiftData

struct StartProfileIntent: LiveActivityIntent {
  @Dependency(key: "ModelContainer")
  private var modelContainer: ModelContainer

  @MainActor
  private var modelContext: ModelContext {
    return modelContainer.mainContext
  }

  @Parameter(title: "Profile") var profile: BlockedProfileEntity

  @Parameter(title: "Minutes (optional)") var durationInMinutes: Int?

  static var title: LocalizedStringResource = "Lock In with Aim Profile"

  static var parameterSummary: some ParameterSummary {
    Summary("Lock in with \(\.$profile)") {
      \.$durationInMinutes
    }
  }

  static var description = IntentDescription(
    "Turns on an Aim profile. You can add a timer length in minutes (15 to 1440)."
  )

  @MainActor
  func perform() async throws -> some IntentResult {
    StrategyManager.shared.startSessionFromBackground(
      profile.id,
      context: modelContext,
      durationInMinutes: durationInMinutes
    )

    return .result()
  }
}
