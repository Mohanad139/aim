import CoreNFC
import SwiftUI

/// Writes NDEF-formatted URLs to NFC tags
///
/// **Supported Tags:**
/// - Blank NTAG (NTAG213, NTAG215, NTAG216)
/// - MiFare Ultralight with NDEF formatting
/// - Other NDEF-compliant tags
///
/// **NOT Supported (will show error):**
/// - Amiibos (proprietary Nintendo format)
/// - Hotel key cards (proprietary lock system data)
/// - Read-only/locked tags
/// - Non-NDEF formatted tags
class NFCWriter: NSObject, ObservableObject {
  var scannedNFCTag: NFCResult?
  var isScanning: Bool = false
  var errorMessage: String?

  private var tagSession: NFCTagReaderSession?
  private var urlToWrite: String?

  func resultFromURL(_ url: String) -> NFCResult {
    return NFCResult(id: url, url: url, DateScanned: Date())
  }

  func writeURL(_ url: String) {
    guard NFCReaderSession.readingAvailable else {
      self.errorMessage = "This device can't write NFC tags."
      return
    }

    guard URL(string: url) != nil else {
      self.errorMessage = "That link isn't valid."
      return
    }

    urlToWrite = url

    // Use NFCTagReaderSession to detect ALL tag types (including non-NDEF)
    // This allows us to show proper errors for Amiibos, hotel cards, etc.
    tagSession = NFCTagReaderSession(
      pollingOption: [.iso14443, .iso15693],
      delegate: self,
      queue: nil
    )
    tagSession?.alertMessage = "Hold the top of your iPhone to a tag to save this profile on it."
    tagSession?.begin()

    isScanning = true
  }
}

// MARK: - NFCTagReaderSessionDelegate
extension NFCWriter: NFCTagReaderSessionDelegate {
  func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {
    // Session became active
  }

  func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
    DispatchQueue.main.async {
      self.isScanning = false

      if let readerError = error as? NFCReaderError {
        switch readerError.code {
        case .readerSessionInvalidationErrorUserCanceled:
          // User canceled - not an error
          break
        case .readerSessionInvalidationErrorSessionTimeout:
          self.errorMessage = "Took too long. Try again."
        case .readerTransceiveErrorTagConnectionLost:
          self.errorMessage = "The tag slipped away. Keep it still."
        default:
          // Log the actual error for debugging
          print("⚠️ NFC Writer error: \(readerError.code.rawValue) - \(error.localizedDescription)")
          self.errorMessage = error.localizedDescription
        }
      }
    }
  }

  func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
    guard let tag = tags.first else {
      session.invalidate(errorMessage: "No tag nearby.")
      return
    }

    session.connect(to: tag) { error in
      if error != nil {
        session.invalidate(
          errorMessage: "Couldn't connect. Keep the tag still and try again.")
        return
      }

      // Handle different tag types
      switch tag {
      case .miFare(let miFareTag):
        self.handleMiFareTagWrite(miFareTag, session: session)
      case .iso15693(let iso15693Tag):
        self.handleISO15693TagWrite(iso15693Tag, session: session)
      case .iso7816:
        // ISO7816 tags (smart cards, payment cards) cannot be written to
        session.invalidate(
          errorMessage: "Aim can't write to this kind of card.")
      case .feliCa:
        // FeliCa tags (Sony) cannot be written to with NDEF
        session.invalidate(
          errorMessage: "Aim can't write to this kind of card.")
      @unknown default:
        session.invalidate(errorMessage: "This tag type isn't supported.")
      }
    }
  }

  // MARK: - MiFare Tag Writing
  private func handleMiFareTagWrite(_ tag: NFCMiFareTag, session: NFCTagReaderSession) {
    // Check if this MiFare tag supports NDEF
    tag.queryNDEFStatus { status, capacity, error in
      if error != nil {
        // Tag doesn't support NDEF queries (Amiibos, hotel cards, etc.)
        session.invalidate(
          errorMessage: "This tag won't take new data. Try a blank NFC tag.")
        return
      }

      switch status {
      case .notSupported:
        // Tag detected but doesn't support NDEF (proprietary format)
        session.invalidate(
          errorMessage: "This tag uses a closed format. Try a blank NFC tag.")
      case .readOnly:
        session.invalidate(
          errorMessage: "This tag is locked, so it can't be changed.")
      case .readWrite:
        self.writeNDEFToTag(tag, session: session, capacity: capacity)
      @unknown default:
        session.invalidate(errorMessage: "Couldn't tell what this tag is.")
      }
    }
  }

  // MARK: - ISO15693 Tag Writing
  private func handleISO15693TagWrite(_ tag: NFCISO15693Tag, session: NFCTagReaderSession) {
    // Check if this ISO15693 tag supports NDEF
    tag.queryNDEFStatus { status, capacity, error in
      if error != nil {
        session.invalidate(
          errorMessage: "This tag won't take new data. Try a blank NFC tag.")
        return
      }

      switch status {
      case .notSupported:
        session.invalidate(
          errorMessage: "This tag uses a closed format. Try a blank NFC tag.")
      case .readOnly:
        session.invalidate(
          errorMessage: "This tag is locked, so it can't be changed.")
      case .readWrite:
        self.writeNDEFToTag(tag, session: session, capacity: capacity)
      @unknown default:
        session.invalidate(errorMessage: "Couldn't tell what this tag is.")
      }
    }
  }

  // MARK: - Write NDEF to Tag
  private func writeNDEFToTag(_ tag: NFCNDEFTag, session: NFCTagReaderSession, capacity: Int) {
    guard let urlString = self.urlToWrite,
      let url = URL(string: urlString),
      let urlPayload = NFCNDEFPayload.wellKnownTypeURIPayload(url: url)
    else {
      session.invalidate(errorMessage: "That link isn't valid.")
      return
    }

    let message = NFCNDEFMessage(records: [urlPayload])

    // Check if the message fits on the tag
    let messageSize = message.length
    if messageSize > capacity {
      session.invalidate(
        errorMessage: "Too much data for this tag (\(messageSize) of \(capacity) bytes).")
      return
    }

    // Write the NDEF message to the tag
    tag.writeNDEF(message) { error in
      if error != nil {
        session.invalidate(
          errorMessage: "Couldn't write the tag. Try again.")
      } else {
        session.alertMessage = "Profile saved to this tag."
        DispatchQueue.main.async {
          self.isScanning = false
        }
        session.invalidate()
      }
    }
  }
}
