import CodeScanner
import SwiftData
import SwiftUI

class QRPauseTimerBlockingStrategy: BlockingStrategy {
  static var id: String = "QRPauseTimerBlockingStrategy"

  var name: String = "QR Timed Pause"
  var description: String =
    "Set a pause length. One scan of a QR code or barcode pauses. Scan again while paused to end the session."
  var color: Color = .indigo
  var pickerCategory: BlockingStrategyPickerCategory = .forever

  var usesQRCode: Bool = true
  var hasPauseMode: Bool = true

  var onSessionCreation: ((SessionStatus) -> Void)?
  var onErrorMessage: ((String) -> Void)?

  private let appBlocker: AppBlockerUtil = AppBlockerUtil()

  func getIdentifier() -> String {
    return QRPauseTimerBlockingStrategy.id
  }

  func startBlocking(
    context: ModelContext,
    profile: BlockedProfiles,
    forceStart: Bool?
  ) -> (any View)? {
    if !profile.shouldAskForStartSettings {
      startPauseTimerSession(
        context: context,
        profile: profile,
        forceStart: forceStart ?? false
      )
      return nil
    }

    let pauseTimerData = StrategyPauseTimerData.toStrategyPauseTimerData(
      from: profile.strategyData
    )

    return PauseDurationView(
      profileName: profile.name,
      initialDurationMinutes: pauseTimerData.pauseDurationInMinutes,
      onDurationSelected: { pauseDurationMinutes in
        // Save the pause duration to the profile
        let pauseTimerData = StrategyPauseTimerData(
          pauseDurationInMinutes: pauseDurationMinutes)
        if let data = StrategyPauseTimerData.toData(from: pauseTimerData) {
          profile.strategyData = data
          profile.updatedAt = Date()
          BlockedProfiles.updateSnapshot(for: profile)
          try? context.save()
        }

        self.startPauseTimerSession(
          context: context,
          profile: profile,
          forceStart: forceStart ?? false
        )
      }
    )
  }

  private func startPauseTimerSession(
    context: ModelContext,
    profile: BlockedProfiles,
    forceStart: Bool
  ) {
    appBlocker.activateRestrictions(for: BlockedProfiles.getSnapshot(for: profile))

    let activeSession = BlockedProfileSession.createSession(
      in: context,
      withTag: Self.id,
      withProfile: profile,
      forceStart: forceStart
    )

    onSessionCreation?(.started(activeSession))
  }

  func stopBlocking(
    context: ModelContext,
    session: BlockedProfileSession
  ) -> (any View)? {
    let isPauseActive = session.isPauseActive
    let heading = isPauseActive ? "Scan to end" : "Scan for a pause"
    let subtitle =
      isPauseActive
      ? "Aim your camera at a code to end this session."
      : "Aim your camera at a code to pause this profile for a while."

    return LabeledCodeScannerView(
      heading: heading,
      subtitle: subtitle
    ) { result in
      switch result {
      case .success(let result):
        let tag = result.string

        // Check strict mode - if physical unblock is set, it must match
        if session.blockedProfile.hasPhysicalUnblockItem(ofType: .qrCode)
          && !session.blockedProfile.canUnblock(withCode: tag, type: .qrCode)
        {
          self.onErrorMessage?(
            "This code isn't one you picked for this profile. Use one of its chosen codes."
          )
          return
        }

        if isPauseActive {
          // Pause is active - user wants to fully stop the session
          DeviceActivityCenterUtil.removePauseTimerActivity(for: session.blockedProfile)
          session.endSession()
          try? context.save()
          self.appBlocker.deactivateRestrictions()
          self.onSessionCreation?(.ended(session.blockedProfile))
        } else {
          // No pause active - initiate pause mode
          DeviceActivityCenterUtil.startPauseTimerActivity(for: session.blockedProfile)

          self.onSessionCreation?(.paused)
        }

      case .failure(let error):
        self.onErrorMessage?(error.localizedDescription)
      }
    }
  }
}
