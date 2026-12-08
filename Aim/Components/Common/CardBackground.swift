import SwiftUI

/// Ink card surface. Active cards get a theme-colored hairline and a faint accent wash;
/// no blobs, no animation.
struct CardBackground: View {
  @EnvironmentObject var themeManager: ThemeManager

  var isActive: Bool
  var customColor: Color?
  var backgroundColor: Color?
  var cornerRadius: CGFloat
  var activeBlobScale: CGFloat

  init(
    isActive: Bool = false,
    customColor: Color? = nil,
    backgroundColor: Color? = nil,
    cornerRadius: CGFloat = 24,
    activeBlobScale: CGFloat = 1,
    activeBlobCount: Int = 5,
    activeBlobSizeRange: ClosedRange<CGFloat> = 0.30...0.55,
    activeBlobWidthRange: ClosedRange<CGFloat> = 1.0...1.0,
    activeBlobHeightRange: ClosedRange<CGFloat> = 1.0...1.0
  ) {
    self.isActive = isActive
    self.customColor = customColor
    self.backgroundColor = backgroundColor
    self.cornerRadius = cornerRadius
    self.activeBlobScale = activeBlobScale
  }

  private var cardColor: Color {
    customColor ?? themeManager.themeColor
  }

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    shape
      .fill(backgroundColor ?? AimPalette.inkRaised)
      .overlay {
        if isActive {
          shape.fill(cardColor.opacity(0.10))
        }
      }
      .overlay(
        shape.strokeBorder(
          isActive ? cardColor.opacity(0.6) : AimPalette.hairline, lineWidth: 1)
      )
  }

  // Utility method to get the card color for other components
  public func getCardColor() -> Color {
    return cardColor
  }
}

#Preview {
  VStack(spacing: 16) {
    CardBackground(isActive: true)
      .frame(height: 170)
    CardBackground()
      .frame(height: 170)
  }
  .padding()
  .aimBackground()
  .environmentObject(ThemeManager.shared)
}
