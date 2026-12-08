import SwiftData
import SwiftUI

enum SessionStatus {
  case started(BlockedProfileSession)
  case ended(BlockedProfiles)
  case paused
}

protocol BlockingStrategy {
  static var id: String { get }
  var name: String { get }
  var description: String { get }
  var iconAssetName: String { get }
  var color: Color { get }
  var pickerCategory: BlockingStrategyPickerCategory { get }

  var usesNFC: Bool { get }
  var usesQRCode: Bool { get }
  var hasTimer: Bool { get }
  var hasPauseMode: Bool { get }
  var startsManually: Bool { get }
  var requiresSameCodeToStop: Bool { get }
  var allowsTimedBreaks: Bool { get }
  var supportsAllowMode: Bool { get }
  var isBeta: Bool { get }
  var startViewPresentationDetents: Set<PresentationDetent> { get }

  // Callback closures session creation
  var onSessionCreation: ((SessionStatus) -> Void)? {
    get set
  }

  var onErrorMessage: ((String) -> Void)? {
    get set
  }

  func getIdentifier() -> String
  func startBlocking(
    context: ModelContext,
    profile: BlockedProfiles,
    forceStart: Bool?
  ) -> (any View)?
  func stopBlocking(context: ModelContext, session: BlockedProfileSession)
    -> (any View)?
}

enum BlockingStrategyPickerCategory: String, CaseIterable {
  case mostPopular
  case easyToStart
  case timers
  case forever
  case moreOptions

  var title: String {
    switch self {
    case .mostPopular:
      return "Top picks"
    case .easyToStart:
      return "Start in the app"
    case .timers:
      return "Timers"
    case .forever:
      return "Advanced"
    case .moreOptions:
      return "Other ways"
    }
  }

  var description: String {
    switch self {
    case .mostPopular:
      return "A tag or code you have to reach for, so every start and stop is a choice."
    case .easyToStart:
      return "Begin with a tap in Aim, then decide how hard stopping should be."
    case .timers:
      return "Set a length up front and the session ends by itself."
    case .forever:
      return "Room for quick opens and timed pauses when you need them."
    case .moreOptions:
      return "Everything else for running a session."
    }
  }
}

enum BlockingStrategyTag: String, Hashable {
  case nfc
  case qr
  case timer
  case pause
  case manualStart
  case beta

  var title: String {
    switch self {
    case .nfc:
      return "NFC"
    case .qr:
      return "QR"
    case .timer:
      return "Timer"
    case .pause:
      return "Pause"
    case .manualStart:
      return "App Start"
    case .beta:
      return "Beta"
    }
  }
}

struct BlockingStrategySessionAction {
  let title: String
  let systemImageName: String
  let assetImageName: String?

  static func stop(isEnabled: Bool = true) -> BlockingStrategySessionAction {
    return BlockingStrategySessionAction(
      title: isEnabled ? "Stop" : "Stop Locked",
      systemImageName: isEnabled ? "stop.fill" : "lock.fill",
      assetImageName: nil
    )
  }
}

extension BlockingStrategy {
  var iconAssetName: String {
    BlockingStrategyArtwork.assetName(for: getIdentifier())
  }

  var usesNFC: Bool { false }
  var usesQRCode: Bool { false }
  var hasTimer: Bool { false }
  var hasPauseMode: Bool { false }
  var startsManually: Bool { false }
  var requiresSameCodeToStop: Bool { false }
  var allowsTimedBreaks: Bool { true }
  var supportsAllowMode: Bool { true }
  var isBeta: Bool { false }
  var startViewPresentationDetents: Set<PresentationDetent> { [.medium, .large] }

  var tags: [BlockingStrategyTag] {
    var tags: [BlockingStrategyTag] = []

    if usesNFC {
      tags.append(.nfc)
    }

    if usesQRCode {
      tags.append(.qr)
    }

    if hasTimer {
      tags.append(.timer)
    }

    if hasPauseMode {
      tags.append(.pause)
    }

    if startsManually {
      tags.append(.manualStart)
    }

    if isBeta {
      tags.append(.beta)
    }

    return tags
  }

  func activeSessionAction(
    isPauseActive: Bool,
    isEnabled: Bool = true
  ) -> BlockingStrategySessionAction {
    guard isEnabled else {
      return BlockingStrategySessionAction(
        title: hasPauseMode && !isPauseActive ? "Can't Pause" : "Stop Locked",
        systemImageName: "lock.fill",
        assetImageName: nil
      )
    }

    guard hasPauseMode else {
      return .stop()
    }

    return BlockingStrategySessionAction(
      title: isPauseActive ? "End" : "Pause",
      systemImageName: isPauseActive ? "stop.fill" : "pause.fill",
      assetImageName: isPauseActive ? nil : "PauseStickerIcon"
    )
  }
}

struct BlockingStrategyIconImage: View {
  let strategy: BlockingStrategy?

  var body: some View {
    Image(strategy?.iconAssetName ?? "AimStickerLogo")
      .resizable()
      .scaledToFit()
  }
}
