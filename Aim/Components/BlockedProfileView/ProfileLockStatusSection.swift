import SwiftUI

struct ProfileLockStatusSection: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let isLocked: Bool
  let isBlocking: Bool
  let onUnlock: () -> Void
  let onLock: () -> Void

  var body: some View {
    Section {
      HStack(alignment: .top, spacing: 12) {
        AimGlyph(systemName: isLocked ? "lock" : "lock.open", size: 36, filled: isLocked)

        VStack(alignment: .leading, spacing: 4) {
          Text(isLocked ? "Locked" : "Open for Changes")
            .font(.headline)
            .foregroundStyle(AimPalette.cream)
          Text(
            isLocked
              ? "Enter the password to edit this profile."
              : "The password stays set. Leaving relocks this profile."
          )
          .font(.subheadline)
          .foregroundStyle(AimPalette.muted)
        }
      }
      .padding(.vertical, 4)

      Button(isLocked ? "Enter Password" : "Lock Now", action: isLocked ? onUnlock : onLock)
        .foregroundStyle(themeManager.themeColor)
        .disabled(isBlocking)
        .accessibilityIdentifier("profileLockAction")
    }
  }
}

#Preview {
  Form {
    ProfileLockStatusSection(isLocked: true, isBlocking: false, onUnlock: {}, onLock: {})
    ProfileLockStatusSection(isLocked: false, isBlocking: false, onUnlock: {}, onLock: {})
  }
  .environmentObject(ThemeManager())
}
