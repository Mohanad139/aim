import SwiftUI

struct StrategyPickerCard: View {
  @EnvironmentObject var themeManager: ThemeManager

  let strategy: BlockingStrategy
  let isSelected: Bool
  let onTap: () -> Void

  var body: some View {
    Button(action: onTap) {
      VStack(alignment: .leading, spacing: 12) {
        HStack(alignment: .top) {
          StrategyGlyph(strategy: strategy, size: 40, filled: isSelected)

          Spacer(minLength: 0)

          if isSelected {
            Image(systemName: "checkmark")
              .font(.system(size: 12, weight: .bold))
              .foregroundStyle(themeManager.themeColor)
          }
        }

        Text(strategy.name)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(AimPalette.cream)
          .multilineTextAlignment(.leading)
          .lineLimit(2)
          .minimumScaleFactor(0.82)
          .frame(maxWidth: .infinity, minHeight: 38, alignment: .topLeading)
      }
      .frame(width: 116)
      .padding(14)
      .background(
        AimPalette.inkRaised, in: RoundedRectangle(cornerRadius: 22, style: .continuous)
      )
      .overlay {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
          .strokeBorder(
            isSelected ? themeManager.themeColor.opacity(0.8) : AimPalette.hairline,
            lineWidth: 1
          )
      }
      .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
    .buttonStyle(.plain)
    .accessibilityLabel(strategy.name)
    .accessibilityHint("Opens what this strategy does")
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }
}
