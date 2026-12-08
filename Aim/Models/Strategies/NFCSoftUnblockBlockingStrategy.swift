import SwiftData
import SwiftUI

final class NFCSoftUnblockBlockingStrategy: BlockingStrategy {
  static var id: String = SoftUnblockSessionLifecycleHandler.nfcStrategyId

  var name: String = "Quick Opens + NFC"
  var description: String =
    "Apps stay blocked, with a few brief opens when you truly need one. Tap an NFC tag to end the session."
  var color: Color = .purple
  var pickerCategory: BlockingStrategyPickerCategory = .forever

  var usesNFC: Bool = true
  var startsManually: Bool = true
  var allowsTimedBreaks: Bool = false
  var supportsAllowMode: Bool = false
  var startViewPresentationDetents: Set<PresentationDetent> = [.large]

  var onSessionCreation: ((SessionStatus) -> Void)?
  var onErrorMessage: ((String) -> Void)?

  private let nfcScanner = NFCScannerUtil()
  private let appBlocker = AppBlockerUtil()

  func getIdentifier() -> String {
    Self.id
  }

  func startBlocking(
    context: ModelContext,
    profile: BlockedProfiles,
    forceStart: Bool?
  ) -> (any View)? {
    if !profile.shouldAskForStartSettings {
      startSession(
        context: context,
        profile: profile,
        forceStart: forceStart ?? false
      )
      return nil
    }

    return SoftUnblockConfigurationView(
      profileName: profile.name,
      initialConfiguration: SoftUnblockStrategyData.decode(profile.strategyData),
      onStart: { configuration in
        guard let data = SoftUnblockStrategyData.encode(configuration) else {
          self.onErrorMessage?("Couldn't save your quick open settings.")
          return
        }

        profile.strategyData = data
        profile.updatedAt = Date()

        do {
          try context.save()
        } catch {
          self.onErrorMessage?("Couldn't save your quick open settings.")
          return
        }

        BlockedProfiles.updateSnapshot(for: profile)

        self.startSession(
          context: context,
          profile: profile,
          forceStart: forceStart ?? false
        )
      }
    )
  }

  private func startSession(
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

    appBlocker.activateRestrictions(for: BlockedProfiles.getSnapshot(for: profile))
    onSessionCreation?(.started(activeSession))
  }

  func stopBlocking(
    context: ModelContext,
    session: BlockedProfileSession
  ) -> (any View)? {
    nfcScanner.onTagScanned = { tag in
      let code = tag.url ?? tag.id

      if session.blockedProfile.hasPhysicalUnblockItem(ofType: .nfc)
        && !session.blockedProfile.canUnblock(withCode: code, type: .nfc)
      {
        self.onErrorMessage?(
          "That tag won't end this profile's session."
        )
        return
      }

      self.endSession(context: context, session: session)
    }

    nfcScanner.scan(profileName: session.blockedProfile.name)
    return nil
  }

  private func endSession(context: ModelContext, session: BlockedProfileSession) {
    session.endSession()

    do {
      try context.save()
    } catch {
      onErrorMessage?("Couldn't save this finished session.")
    }

    appBlocker.deactivateRestrictions()
    onSessionCreation?(.ended(session.blockedProfile))
  }
}
