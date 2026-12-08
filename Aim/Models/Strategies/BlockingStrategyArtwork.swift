// Shared by the strategy picker and widgets; contains no blocking behavior.
enum BlockingStrategyArtwork {
  /// SF Symbol shown inside an AimGlyph for each strategy.
  static func symbolName(for strategyID: String?) -> String {
    switch strategyID {
    case "ManualBlockingStrategy": return "hand.tap"
    case "NFCBlockingStrategy": return "wave.3.right"
    case "NFCManualBlockingStrategy": return "wave.3.right"
    case "NFCPauseTimerBlockingStrategy": return "pause"
    case "NFCSoftUnblockBlockingStrategy": return "wave.3.right"
    case "NFCTimerBlockingStrategy": return "timer"
    case "QRCodeBlockingStrategy": return "qrcode"
    case "QRManualBlockingStrategy": return "qrcode"
    case "QRPauseTimerBlockingStrategy": return "pause"
    case "QRSoftUnblockBlockingStrategy": return "qrcode"
    case "QRTimerBlockingStrategy": return "timer"
    case "ShortcutTimerBlockingStrategy": return "timer"
    default: return "scope"
    }
  }

  /// Legacy sticker asset names. Still used by the widget and `BlockingStrategy.iconAssetName`.
  static func assetName(for strategyID: String?) -> String {
    switch strategyID {
    case "ManualBlockingStrategy": return "ManualLogoSticker"
    case "NFCBlockingStrategy": return "NFCStickerLogo"
    case "NFCManualBlockingStrategy": return "Manual+NFCSticker"
    case "NFCPauseTimerBlockingStrategy": return "NFCPauseSticker"
    case "NFCSoftUnblockBlockingStrategy": return "Soft Unblock + NFC"
    case "NFCTimerBlockingStrategy": return "NFC+TimerSticker"
    case "QRCodeBlockingStrategy": return "QRStickerLogo"
    case "QRManualBlockingStrategy": return "Manual+QRSticker"
    case "QRPauseTimerBlockingStrategy": return "QRPauseSticker"
    case "QRSoftUnblockBlockingStrategy": return "Soft Unblock + QR"
    case "QRTimerBlockingStrategy": return "QR+TimerSticker"
    case "ShortcutTimerBlockingStrategy": return "Manual + Timer"
    default: return "NFCStickerLogo"
    }
  }
}
