import SwiftUI

struct InsightsSummaryRow: View {
  let icon: String
  let label: String
  let value: String

  var body: some View {
    HStack(spacing: 12) {
      AimGlyph(systemName: icon.replacingOccurrences(of: ".fill", with: ""), size: 30)

      Text(label)
        .font(.body)
        .foregroundStyle(AimPalette.muted)

      Spacer()

      Text(value)
        .font(.body)
        .fontWeight(.medium)
        .monospacedDigit()
        .foregroundStyle(AimPalette.cream)
    }
    .padding(.vertical, 4)
  }
}

#Preview("Row") {
  List {
    Section("Summary") {
      InsightsSummaryRow(
        icon: "clock.fill",
        label: "Time Focused",
        value: "5h 30m"
      )
      InsightsSummaryRow(
        icon: "cup.and.saucer.fill",
        label: "Time on Break",
        value: "45m"
      )
      InsightsSummaryRow(
        icon: "tag.fill",
        label: "Profile ID",
        value: "abc12345..."
      )
    }
    .listRowBackground(AimPalette.inkRaised)
  }
  .scrollContentBackground(.hidden)
  .aimBackground()
  .environmentObject(ThemeManager.shared)
}
