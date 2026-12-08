import Foundation

enum PauseActiveSessionError: LocalizedError, Equatable {
  case noActiveSession
  case unsupportedStrategy(profileName: String)
  case alreadyPaused(profileName: String)
  case breakActive(profileName: String)
  case schedulingFailed(profileName: String, reason: String)

  var errorDescription: String? {
    switch self {
    case .noActiveSession:
      return "There's no Aim session running to pause."
    case .unsupportedStrategy(let profileName):
      return "\(profileName) uses a strategy without pauses."
    case .alreadyPaused(let profileName):
      return "\(profileName) is paused right now."
    case .breakActive(let profileName):
      return "\(profileName) is on a break. Finish the break, then pause."
    case .schedulingFailed(let profileName, let reason):
      return "Aim couldn't pause \(profileName): \(reason)"
    }
  }
}
