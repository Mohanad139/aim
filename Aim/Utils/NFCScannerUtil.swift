import CoreNFC
import SwiftUI

struct NFCResult: Equatable {
  var id: String
  var url: String?
  var DateScanned: Date
}

class NFCScannerUtil: NSObject {
  // Callback closures for handling results and errors
  var onTagScanned: ((NFCResult) -> Void)?
  var onError: ((String) -> Void)?

  private var nfcSession: NFCReaderSession?
  private var urlToWrite: String?

  func scan(profileName: String) {
    guard NFCReaderSession.readingAvailable else {
      self.onError?("This device can't read NFC tags.")
      return
    }

    nfcSession = NFCTagReaderSession(
      pollingOption: [.iso14443, .iso15693],
      delegate: self,
      queue: nil
    )
    nfcSession?.alertMessage = "Hold the top of your iPhone to a tag for " + profileName
    nfcSession?.begin()
  }

  func writeURL(_ url: String) {
    guard NFCReaderSession.readingAvailable else {
      self.onError?("This device can't write NFC tags.")
      return
    }

    guard URL(string: url) != nil else {
      self.onError?("That link isn't valid.")
      return
    }

    urlToWrite = url

    // Using NFCNDEFReaderSession for writing
    let ndefSession = NFCNDEFReaderSession(
      delegate: self, queue: nil, invalidateAfterFirstRead: false)
    ndefSession.alertMessage =
      "Hold the top of your iPhone to a tag to save this profile on it."
    ndefSession.begin()
  }
}

// MARK: - NFCTagReaderSessionDelegate
extension NFCScannerUtil: NFCTagReaderSessionDelegate {
  func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {
    // Session started
  }

  func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
    DispatchQueue.main.async {
      self.onError?(error.localizedDescription)
    }
  }

  func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
    guard let tag = tags.first else { return }

    session.connect(to: tag) { error in
      if let error = error {
        session.invalidate(errorMessage: "Couldn't connect to the tag: \(error.localizedDescription)")
        return
      }

      switch tag {
      case .iso15693(let tag):
        self.readISO15693Tag(tag, session: session)
      case .iso7816(let tag):
        self.readISO7816Tag(tag, session: session)
      case .miFare(let tag):
        self.readMiFareTag(tag, session: session)
      default:
        session.invalidate(errorMessage: "This tag type isn't supported.")
      }
    }
  }

  private func updateWithNDEFMessageURL(_ message: NFCNDEFMessage) -> String? {
    let urls: [URLComponents] = message.records.compactMap {
      (payload: NFCNDEFPayload) -> URLComponents? in
      if let url = payload.wellKnownTypeURIPayload() {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        if components?.host == "aim.app" && components?.scheme == "https" {
          return components
        }
      }
      return nil
    }

    guard urls.count == 1, let item = urls.first?.string else {
      return nil
    }

    return item
  }

  private func readMiFareTag(_ tag: NFCMiFareTag, session: NFCTagReaderSession) {
    tag.readNDEF { (message: NFCNDEFMessage?, error: Error?) in
      if error != nil || message == nil {
        let tagId = tag.identifier.hexEncodedString()

        if let error = error {
          print(
            "⚠️ NDEF read failed (non-critical): \(error.localizedDescription). using tag id: \(tagId)"
          )
        }

        // Still use the identifier - works for all tag types
        self.handleTagData(
          id: tagId,
          url: nil,
          session: session
        )
        return
      }

      let url = self.updateWithNDEFMessageURL(message!)
      self.handleTagData(
        id: tag.identifier.hexEncodedString(),
        url: url,
        session: session
      )
    }
  }

  private func readISO15693Tag(_ tag: NFCISO15693Tag, session: NFCTagReaderSession) {
    tag.readNDEF { (message: NFCNDEFMessage?, error: Error?) in
      if error != nil || message == nil {
        let tagId = tag.identifier.hexEncodedString()

        if let error = error {
          print(
            "⚠️ ISO15693 NDEF read failed (non-critical): \(error.localizedDescription). using tag id: \(tagId)"
          )
        }

        self.handleTagData(
          id: tagId,
          url: nil,
          session: session
        )
        return
      }

      let url = self.updateWithNDEFMessageURL(message!)
      self.handleTagData(
        id: tag.identifier.hexEncodedString(),
        url: url,
        session: session
      )
    }
  }

  private func readISO7816Tag(_ tag: NFCISO7816Tag, session: NFCTagReaderSession) {
    let tagId = tag.identifier.hexEncodedString()
    self.handleTagData(
      id: tagId,
      url: nil,
      session: session
    )
  }

  private func handleTagData(id: String, url: String?, session: NFCTagReaderSession) {
    let result = NFCResult(id: id, url: url, DateScanned: Date())

    DispatchQueue.main.async {
      self.onTagScanned?(result)
      session.invalidate()
    }
  }
}

// New NDEF Writing Support
extension NFCScannerUtil: NFCNDEFReaderSessionDelegate {
  func readerSession(
    _ session: NFCNDEFReaderSession,
    didDetectNDEFs messages: [NFCNDEFMessage]
  ) {
    // Not used for writing
  }

  func readerSession(
    _ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]
  ) {
    guard let tag = tags.first else {
      session.invalidate(errorMessage: "No tag nearby.")
      return
    }

    session.connect(to: tag) { error in
      if let error = error {
        session.invalidate(
          errorMessage:
            "Couldn't connect to the tag: \(error.localizedDescription)")
        return
      }

      tag.queryNDEFStatus { status, capacity, error in
        guard error == nil else {
          session.invalidate(errorMessage: "Couldn't read this tag.")
          return
        }

        switch status {
        case .notSupported:
          session.invalidate(
            errorMessage: "This tag type isn't supported.")
        case .readOnly:
          session.invalidate(errorMessage: "This tag is locked for writing.")
        case .readWrite:
          self.handleReadWrite(session, tag: tag)
        @unknown default:
          session.invalidate(errorMessage: "Couldn't tell what this tag is.")
        }
      }
    }
  }

  func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {
    // Session became active
  }

  func readerSession(
    _ session: NFCNDEFReaderSession, didInvalidateWithError error: Error
  ) {
    DispatchQueue.main.async {
      if let readerError = error as? NFCReaderError {
        switch readerError.code {
        case .readerSessionInvalidationErrorFirstNDEFTagRead,
          .readerSessionInvalidationErrorUserCanceled:
          // User canceled or first tag read
          break
        default:
          self.onError?(readerError.localizedDescription)
        }
      }
    }
  }

  private func handleReadWrite(
    _ session: NFCNDEFReaderSession, tag: NFCNDEFTag
  ) {
    guard let urlString = self.urlToWrite,
      let url = URL(string: urlString),
      let urlPayload = NFCNDEFPayload.wellKnownTypeURIPayload(url: url)
    else {
      session.invalidate(errorMessage: "That link isn't valid.")
      return
    }

    let message = NFCNDEFMessage(records: [urlPayload])
    tag.writeNDEF(message) { error in
      if let error = error {
        session.invalidate(
          errorMessage: "Couldn't write the tag: \(error.localizedDescription)")
      } else {
        session.alertMessage = "Tag is ready."
        session.invalidate()
      }
    }
  }
}

extension Data {
  func hexEncodedString() -> String {
    return map { String(format: "%02hhX", $0) }.joined()
  }
}
