import Foundation

enum BreakSessionError: LocalizedError, Equatable {
  case noActiveSession
  case breaksUnavailable(profileName: String)
  case pauseActive(profileName: String)
  case allowanceExhausted(profileName: String)
  case schedulingFailed(reason: String)

  var errorDescription: String? {
    switch self {
    case .noActiveSession:
      return "Breaks need a running Aim session first."
    case .breaksUnavailable(let profileName):
      return
        "\(profileName) can't take a break right now. Look at its break settings and strategy."
    case .pauseActive(let profileName):
      return "\(profileName) is paused. End the pause, then take your break."
    case .allowanceExhausted(let profileName):
      return "\(profileName) has used all of its break time."
    case .schedulingFailed(let reason):
      return "Aim couldn't set when this break ends: \(reason)"
    }
  }
}
