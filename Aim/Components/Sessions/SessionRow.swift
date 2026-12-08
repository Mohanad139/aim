import Foundation
import SwiftUI

struct SessionRow: View {
  var session: BlockedProfileSession

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(DateFormatters.formatSessionDate(session.startTime))
        .font(.subheadline)
        .fontWeight(.semibold)
        .foregroundStyle(AimPalette.muted)

      HStack(alignment: .firstTextBaseline, spacing: 8) {
        Text(DateFormatters.formatDurationHoursMinutes(session.duration))
          .font(.aimDisplay(24, weight: .semibold))
          .monospacedDigit()
          .foregroundStyle(AimPalette.cream)

        Text("total")
          .font(.aimEyebrow)
          .tracking(1.2)
          .textCase(.uppercase)
          .foregroundStyle(AimPalette.faint)
      }

      if session.totalBreakDuration > 0 {
        HStack(spacing: 6) {
          Image(systemName: "cup.and.saucer")
            .font(.caption)
          Text("\(Int(session.totalBreakDuration / 60))m")
            .monospacedDigit()
        }
        .font(.caption)
        .foregroundStyle(AimPalette.muted)
      }
    }
    .padding(.vertical, 6)
    .frame(maxWidth: .infinity, alignment: .leading)
    .contentShape(Rectangle())
  }
}
