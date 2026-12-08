import SwiftUI

/// Strategy icon as an AimGlyph (replaces the legacy sticker art).
struct StrategyGlyph: View {
  let strategy: BlockingStrategy?
  var size: CGFloat = 44
  var tint: Color? = nil
  var filled = false

  var body: some View {
    AimGlyph(
      systemName: BlockingStrategyArtwork.symbolName(for: strategy?.getIdentifier()),
      size: size,
      tint: tint,
      filled: filled
    )
  }
}
