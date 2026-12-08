import SwiftData
import SwiftUI

class QRTimerBlockingStrategy: BlockingStrategy {
  static var id: String = "QRTimerBlockingStrategy"

  var name: String = "QR + Timer"
  var description: String =
    "Set how long the block runs. Scan any QR code or barcode to end it sooner, or pick specific codes in the profile."
  var color: Color = .mint
  var pickerCategory: BlockingStrategyPickerCategory = .timers

  var usesQRCode: Bool = true
  var hasTimer: Bool = true

  var onSessionCreation: ((SessionStatus) -> Void)?
  var onErrorMessage: ((String) -> Void)?

  private let appBlocker: AppBlockerUtil = AppBlockerUtil()

  func getIdentifier() -> String {
    return QRTimerBlockingStrategy.id
  }

  func startBlocking(
    context: ModelContext,
    profile: BlockedProfiles,
    forceStart: Bool?
  ) -> (any View)? {
    if !profile.shouldAskForStartSettings {
      startTimerSession(
        context: context,
        profile: profile,
        forceStart: forceStart ?? false
      )
      return nil
    }

    return TimerDurationView(
      profileName: profile.name,
      initialConfiguration: StrategyTimerData.decode(profile.strategyData),
      onDurationSelected: { duration in
        if let strategyTimerData = StrategyTimerData.toData(from: duration) {
          // Store the timer data so that its selected for the next time the profile is started
          // This is also useful if the profile is started from the background like a shortcut or intent
          profile.strategyData = strategyTimerData
          profile.updatedAt = Date()
          BlockedProfiles.updateSnapshot(for: profile)
          try? context.save()
        }

        self.startTimerSession(
          context: context,
          profile: profile,
          forceStart: forceStart ?? false
        )
      }
    )
  }

  private func startTimerSession(
    context: ModelContext,
    profile: BlockedProfiles,
    forceStart: Bool
  ) {
    let activeSession = BlockedProfileSession.createSession(
      in: context,
      withTag: Self.id,
      withProfile: profile,
      forceStart: forceStart
    )

    DeviceActivityCenterUtil.startStrategyTimerActivity(for: profile)

    onSessionCreation?(.started(activeSession))
  }

  func stopBlocking(
    context: ModelContext,
    session: BlockedProfileSession
  ) -> (any View)? {
    return LabeledCodeScannerView(
      heading: "Scan to end",
      subtitle: "Aim your camera at a code to turn this profile off."
    ) { result in
      switch result {
      case .success(let result):
        let tag = result.string

        if session.blockedProfile.hasPhysicalUnblockItem(ofType: .qrCode)
          && !session.blockedProfile.canUnblock(withCode: tag, type: .qrCode)
        {
          self.onErrorMessage?(
            "This code isn't one you picked for this profile. Use one of its chosen codes."
          )
          return
        }

        session.endSession()
        try? context.save()
        self.appBlocker.deactivateRestrictions()

        self.onSessionCreation?(.ended(session.blockedProfile))
      case .failure(let error):
        self.onErrorMessage?(error.localizedDescription)
      }
    }
  }
}
