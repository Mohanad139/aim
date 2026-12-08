import AppIntents
import SwiftData

struct ProfileControlIntent: SetValueIntent, LiveActivityIntent {
  static var title: LocalizedStringResource = "Turn Aim Profile On or Off"
  static var isDiscoverable = false

  @Parameter(title: "Profile ID") var profileID: String
  @Parameter(title: "Active") var value: Bool

  #if !AIM_WIDGET_EXTENSION
    @Dependency(key: "ModelContainer") private var modelContainer: ModelContainer
  #endif

  init() {}

  init(profileID: String) {
    self.profileID = profileID
  }

  @MainActor
  func perform() async throws -> some IntentResult {
    // LiveActivityIntent runs in the app, where the blocking services are available.
    try AimControlError.requireAppProcess()
    #if !AIM_WIDGET_EXTENSION
      guard let id = UUID(uuidString: profileID) else {
        throw AimControlError.profileUnavailable
      }
      try StrategyManager.shared.setProfileActiveFromControl(
        value, profileID: id, context: modelContainer.mainContext
      )
    #endif
    return .result()
  }
}
