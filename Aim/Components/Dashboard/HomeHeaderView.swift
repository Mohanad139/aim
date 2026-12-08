import SwiftUI

struct HomeHeaderView: View {
  @EnvironmentObject private var themeManager: ThemeManager
  let onSupportTapped: () -> Void
  let onSettingsTapped: () -> Void
  var showsSupportTitle = true
  var titleFont: Font = .largeTitle

  var body: some View {
    HStack(alignment: .center, spacing: 10) {
      ReticleMark(color: themeManager.themeColor)
        .frame(width: 26, height: 26)
      Text("aim")
        .font(.aimDisplay(28, weight: .heavy))
        .foregroundStyle(AimPalette.cream)
        .accessibilityAddTraits(.isHeader)
      Spacer()
      AimIconButton(systemName: "questionmark", accessibilityLabel: "Support", action: onSupportTapped)
      AimIconButton(systemName: "slider.horizontal.3", accessibilityLabel: "Settings", action: onSettingsTapped)
    }
    .padding(.horizontal, 20)
    .padding(.top, 12)
  }
}

#Preview {
  HomeHeaderView(onSupportTapped: {}, onSettingsTapped: {})
    .aimBackground()
    .environmentObject(ThemeManager.shared)
}
