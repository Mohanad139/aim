import SwiftUI

struct StrategyRow: View {
  @EnvironmentObject var themeManager: ThemeManager

  enum AccessoryStyle {
    case selection
    case chevron
    case none
  }

  let strategy: BlockingStrategy
  let isSelected: Bool
  let onTap: () -> Void
  var accessoryStyle: AccessoryStyle = .selection

  private func backgroundColor(for tag: BlockingStrategyTag) -> Color {
    if tag == .beta {
      return themeManager.themeColor.opacity(0.16)
    }

    return AimPalette.inkHigh
  }

  private func foregroundColor(for tag: BlockingStrategyTag) -> Color {
    if tag == .beta {
      return themeManager.themeColor
    }

    return AimPalette.muted
  }

  var body: some View {
    Button(action: onTap) {
      VStack(alignment: .leading, spacing: 8) {
        HStack(alignment: .center, spacing: 8) {
          StrategyGlyph(
            strategy: strategy, size: 34,
            filled: accessoryStyle == .selection && isSelected)

          Text(strategy.name)
            .font(.headline)
            .foregroundStyle(
              accessoryStyle == .selection && isSelected ? themeManager.themeColor : AimPalette.cream)

          Spacer(minLength: 8)

          if accessoryStyle == .selection {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
              .foregroundStyle(isSelected ? themeManager.themeColor : AimPalette.faint)
              .font(.system(size: 20))
          } else if accessoryStyle == .chevron {
            Image(systemName: "chevron.right")
              .foregroundStyle(AimPalette.faint)
              .font(.system(size: 14, weight: .semibold))
          }
        }

        Text(strategy.description)
          .font(.subheadline)
          .foregroundStyle(AimPalette.muted)
          .lineLimit(2)

        if !strategy.tags.isEmpty {
          HStack(spacing: 6) {
            ForEach(strategy.tags, id: \.self) { tag in
              Text(tag.title)
                .font(.caption2)
                .fontWeight(tag == .beta ? .semibold : .medium)
                .foregroundStyle(foregroundColor(for: tag))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(backgroundColor(for: tag))
                .clipShape(Capsule())
            }
          }
        }
      }
      .padding(.vertical, 4)
    }
    .buttonStyle(PlainButtonStyle())
  }
}

#Preview {
  StrategyRow(strategy: NFCBlockingStrategy(), isSelected: true, onTap: {})
    .environmentObject(ThemeManager.shared)
}
