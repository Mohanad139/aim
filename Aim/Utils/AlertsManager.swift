import Combine
import FamilyControls
import Foundation

class AlertsManager: ObservableObject {
  static let shared = AlertsManager()

  @Published var alerts: [HomeAlert] = []
  @Published var selectedAlert: HomeAlert?

  func refreshAlerts(
    profiles: [BlockedProfiles],
    authorizationStatus: AuthorizationStatus
  ) {
    var updatedAlerts: [HomeAlert] = []

    if authorizationStatus != .approved {
      updatedAlerts.append(
        HomeAlert(
          type: .screenTimeAccess,
          title: "Aim needs Screen Time",
          message: "Nothing is blocked until you turn access back on.",
          detailMessage:
            "Aim uses Screen Time to block apps and websites. Turn access back on and blocking picks up again.",
          primaryActionTitle: "Turn On Screen Time",
          iconName: "exclamationmark.shield.fill"
        ))
    }

    updatedAlerts.append(
      contentsOf:
        profiles
        .filter { $0.scheduleIsOutOfSync }
        .map { profile in
          HomeAlert(
            type: .scheduleOutOfSync(profileId: profile.id),
            title: "Schedule stopped",
            message: "\(profile.name) won't start on schedule.",
            detailMessage:
              "\(profile.name) still has its schedule, but iOS stopped watching it. Other blocking apps running alongside Aim are the usual cause, so turn them off.",
            primaryActionTitle: "Repair",
            iconName: "calendar.badge.exclamationmark"
          )
        }
    )

    alerts = updatedAlerts
    clearSelectedAlertIfResolved()
  }

  func present(_ alert: HomeAlert) {
    selectedAlert = alert
  }

  func disabledReason(
    for alert: HomeAlert,
    profiles: [BlockedProfiles],
    isBlocking: Bool
  ) -> String? {
    switch alert.type {
    case .screenTimeAccess:
      return nil
    case .scheduleOutOfSync(let profileId):
      if profile(with: profileId, in: profiles) == nil {
        return "Aim can't find this profile anymore."
      }

      if isBlocking {
        return "End your current session, then repair this schedule."
      }

      return nil
    }
  }

  func canRunPrimaryAction(
    for alert: HomeAlert,
    profiles: [BlockedProfiles],
    isBlocking: Bool
  ) -> Bool {
    return disabledReason(for: alert, profiles: profiles, isBlocking: isBlocking) == nil
  }

  func runPrimaryAction(
    for alert: HomeAlert,
    profiles: [BlockedProfiles],
    isBlocking: Bool,
    requestAuthorizer: RequestAuthorizer,
    onScheduleRepaired: () -> Void
  ) {
    guard canRunPrimaryAction(for: alert, profiles: profiles, isBlocking: isBlocking) else {
      return
    }

    switch alert.type {
    case .screenTimeAccess:
      requestAuthorizer.requestAuthorization()
    case .scheduleOutOfSync(let profileId):
      guard let profile = profile(with: profileId, in: profiles) else { return }
      DeviceActivityCenterUtil.scheduleTimerActivity(for: profile)
      onScheduleRepaired()
    }
  }

  private func clearSelectedAlertIfResolved() {
    guard let selectedAlert else { return }
    if !alerts.contains(where: { $0.id == selectedAlert.id }) {
      self.selectedAlert = nil
    }
  }

  private func profile(with id: UUID, in profiles: [BlockedProfiles]) -> BlockedProfiles? {
    return profiles.first { $0.id == id }
  }
}
