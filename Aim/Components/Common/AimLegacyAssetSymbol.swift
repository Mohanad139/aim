import Foundation

/// Maps legacy sticker asset names (still passed around by models and callers) to the
/// SF Symbol Aim shows in their place.
func aimSymbolForLegacyAsset(_ name: String?, fallback: String = "scope") -> String {
  guard let name else { return fallback }
  let key = name.lowercased()
  if key.contains("nfc") { return "wave.3.right" }
  if key.contains("qr") { return "qrcode" }
  if key.contains("barcode") { return "barcode" }
  if key.contains("timer") { return "timer" }
  if key.contains("coffee") || key.contains("break") { return "cup.and.saucer" }
  if key.contains("pause") { return "pause" }
  if key.contains("stop") { return "stop.fill" }
  if key.contains("shield") { return "shield.lefthalf.filled" }
  if key.contains("lock") { return "lock" }
  if key.contains("fire") || key.contains("alarm") { return "light.beacon.max" }
  if key.contains("flag") { return "flag.checkered" }
  if key.contains("play") { return "scope" }
  if key.contains("manual") || key.contains("hand") { return "hand.tap" }
  return fallback
}
