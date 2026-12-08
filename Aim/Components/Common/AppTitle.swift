import SwiftUI

struct AppTitle: View {
  let title: String
  let font: Font
  let fontWeight: Font.Weight
  let horizontalPadding: CGFloat

  init(
    _ title: String = "Aim",
    font: Font = .aimDisplay(34),
    fontWeight: Font.Weight = .bold,
    horizontalPadding: CGFloat = 16
  ) {
    self.title = title
    self.font = font
    self.fontWeight = fontWeight
    self.horizontalPadding = horizontalPadding
  }

  var body: some View {
    Text(title)
      .font(font)
      .fontWeight(fontWeight)
      .foregroundStyle(AimPalette.cream)
      .padding(.horizontal, horizontalPadding)
  }
}

// Preview
#Preview {
  VStack(spacing: 24) {
    AppTitle()

    AppTitle("Aim", font: .title, fontWeight: .semibold)

    AppTitle("Sample Title", font: .title2, fontWeight: .medium, horizontalPadding: 24)
  }
  .padding(20)
}
