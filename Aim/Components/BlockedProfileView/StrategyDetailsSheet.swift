import SwiftUI

struct StrategyDetailsSheet: View {
  @EnvironmentObject var themeManager: ThemeManager

  let strategy: BlockingStrategy
  let isSelected: Bool
  let onCancel: () -> Void
  let onSelect: () -> Void

  var body: some View {
    NavigationStack {
      ContentSizedSheetScrollView {
        VStack(spacing: 22) {
          StrategyGlyph(strategy: strategy, size: 88, filled: isSelected)

          VStack(spacing: 10) {
            Text(strategy.name)
              .font(.aimDisplay(24))
              .foregroundStyle(AimPalette.cream)
              .multilineTextAlignment(.center)

            Text(strategy.description)
              .font(.body)
              .foregroundStyle(AimPalette.muted)
              .multilineTextAlignment(.center)
              .fixedSize(horizontal: false, vertical: true)
          }
          .padding(.horizontal, 8)

          ActionButton(
            title: isSelected ? "Selected" : "Go with this one",
            backgroundColor: themeManager.themeColor,
            isDisabled: isSelected,
            action: onSelect
          )
        }
        .padding(24)
      }
      .aimBackground()
      .navigationTitle("Details")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(action: onCancel) {
            Image(systemName: "xmark")
          }
          .accessibilityLabel("Cancel")
        }
      }
    }
  }
}

#Preview {
  @Previewable @State var isPresented = true

  Color.clear
    .sheet(isPresented: $isPresented) {
      StrategyDetailsSheet(
        strategy: NFCSoftUnblockBlockingStrategy(),
        isSelected: false,
        onCancel: { isPresented = false },
        onSelect: { isPresented = false }
      )
      .contentSizedSheetPresentation()
      .environmentObject(ThemeManager())
    }
}
