import AppIntents
import SwiftUI
import WidgetKit

struct ProfileSessionControl: ControlWidget {
  var body: some ControlWidgetConfiguration {
    AppIntentControlConfiguration(
      kind: "AimProfileSessionControl", provider: ProfileSessionControlProvider()
    ) { state in
      ControlWidgetToggle(
        state.name,
        isOn: state.isActive,
        action: ProfileControlIntent(profileID: state.profileID)
      ) { isActive in
        Label(isActive ? "Active" : "Start", systemImage: state.icon.systemImage)
          .controlWidgetActionHint(isActive ? "End session" : "Begin session")
      }
      .tint(ThemeManager.shared.themeColor)
    }
    .displayName("Aim Profile")
    .description(
      "Start a profile like the Start Aim Profile shortcut, or stop it when background stops are allowed."
    )
    .promptsForUserConfiguration()
  }
}

struct ProfileSessionControlConfiguration: ControlConfigurationIntent {
  static var title: LocalizedStringResource = "Pick Profile"

  @Parameter(title: "Profile") var profile: WidgetProfileEntity?
  @Parameter(title: "Icon", default: .hourglass) var icon: AimControlIcon
}

struct ProfileSessionControlProvider: AppIntentControlValueProvider {
  struct Value {
    var profileID: String
    var name: String
    var isActive: Bool
    var icon: AimControlIcon
  }

  func previewValue(configuration: ProfileSessionControlConfiguration) -> Value {
    Value(
      profileID: configuration.profile?.id ?? "",
      name: configuration.profile?.name ?? "Aim Profile", isActive: false,
      icon: configuration.icon
    )
  }

  func currentValue(configuration: ProfileSessionControlConfiguration) async throws -> Value {
    let profiles = try await WidgetDataStore.profiles()
    let profile = profiles.first { $0.id == configuration.profile?.id }
    let state = AimControlState(session: SharedData.getActiveSharedSession())
    return Value(
      profileID: profile?.id ?? "", name: profile?.name ?? "Pick Profile",
      isActive: state.isProfileActive(profile?.id), icon: configuration.icon
    )
  }
}
