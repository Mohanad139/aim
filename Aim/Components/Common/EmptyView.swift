import SwiftUI

struct EmptyView: View {
  let iconName: String
  let headingText: String

  var body: some View {
    VStack {
      Spacer()

      AimGlyph(systemName: iconName, size: 72, tint: AimPalette.muted)

      Text(headingText)
        .font(.aimDisplay(17, weight: .semibold))
        .multilineTextAlignment(.center)
        .foregroundStyle(AimPalette.muted)
        .padding()

      Spacer()
    }
  }
}

#Preview {
  EmptyView(iconName: "tray", headingText: "Nothing here yet")
    .aimBackground()
    .environmentObject(ThemeManager.shared)
}
