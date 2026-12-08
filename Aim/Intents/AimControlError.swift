import Foundation

enum AimControlError: LocalizedError, Equatable {
  case appUnavailable
  case profileUnavailable
  case anotherProfileActive
  case backgroundStopDisabled
  case sessionChanged
  case actionFailed(String)

  static func requireAppProcess() throws {
    #if AIM_WIDGET_EXTENSION
      throw AimControlError.appUnavailable
    #endif
  }

  var errorDescription: String? {
    switch self {
    case .appUnavailable:
      return "Open Aim, then use the control again."
    case .profileUnavailable:
      return "Pick one of your Aim profiles in this control's settings."
    case .anotherProfileActive:
      return "A different Aim profile is running right now."
    case .backgroundStopDisabled:
      return "This profile can only be stopped inside Aim."
    case .sessionChanged:
      return "Your session changed in the meantime. Use the control again."
    case .actionFailed(let message):
      return message
    }
  }
}
