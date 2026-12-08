import CodeScanner
import SwiftData
import SwiftUI

class QRCodeBlockingStrategy: BlockingStrategy {
  static var id: String = "QRCodeBlockingStrategy"

  var name: String = "QR or Barcode"
  var description: String =
    "Scan a QR code or barcode to lock in. Scan that same code to let go."
  var color: Color = .pink
  var pickerCategory: BlockingStrategyPickerCategory = .mostPopular

  var usesQRCode: Bool = true
  var requiresSameCodeToStop: Bool = true

  var onSessionCreation: ((SessionStatus) -> Void)?
  var onErrorMessage: ((String) -> Void)?

  private let appBlocker: AppBlockerUtil = AppBlockerUtil()

  func getIdentifier() -> String {
    return QRCodeBlockingStrategy.id
  }

  func startBlocking(
    context: ModelContext,
    profile: BlockedProfiles,
    forceStart: Bool?
  ) -> (any View)? {
    return LabeledCodeScannerView(
      heading: "Scan to begin",
      subtitle: "Aim your camera at a code to turn this profile on."
    ) { result in
      switch result {
      case .success(let result):
        self.appBlocker.activateRestrictions(for: BlockedProfiles.getSnapshot(for: profile))

        let tag = result.string
        let activeSession =
          BlockedProfileSession
          .createSession(
            in: context,
            withTag: tag,
            withProfile: profile,
            forceStart: forceStart ?? false
          )
        self.onSessionCreation?(.started(activeSession))
      case .failure(let error):
        self.onErrorMessage?(error.localizedDescription)
      }
    }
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

        // Validate the scanned QR code for unblocking
        if session.blockedProfile.hasPhysicalUnblockItem(ofType: .qrCode) {
          if !session.blockedProfile.canUnblock(withCode: tag, type: .qrCode) {
            self.onErrorMessage?(
              "This code isn't one you picked for this profile. Use one of its chosen codes."
            )
            return
          }
        } else if !session.forceStarted && session.tag != tag {
          // No physical unblock code - must use original session code (unless force started)
          self.onErrorMessage?(
            "Scan the code you started with to end the session."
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
