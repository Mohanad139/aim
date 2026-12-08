import SwiftUI

struct AppIconPicker: View {
  @EnvironmentObject private var themeManager: ThemeManager

  @State private var selectedIconName = UIApplication.shared.alternateIconName
  @State private var isChangingIcon = false
  @State private var showError = false
  @State private var errorMessage = ""

  var body: some View {
    Section("App Icon") {
      HStack(spacing: 6) {
        ForEach(AppIconOption.allCases) { icon in
          Button {
            select(icon)
          } label: {
            VStack(spacing: 6) {
              Image(icon.previewAssetName)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                  RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(
                      isSelected(icon) ? themeManager.themeColor : .clear,
                      lineWidth: 2
                    )
                }
                .overlay(alignment: .topTrailing) {
                  if isSelected(icon) {
                    Image(systemName: "checkmark.circle.fill")
                      .symbolRenderingMode(.palette)
                      .foregroundStyle(AimPalette.onAccent, themeManager.themeColor)
                      .background(Circle().fill(AimPalette.inkRaised))
                      .offset(x: 6, y: -6)
                  }
                }

              Text(icon.displayName)
                .font(.caption)
                .foregroundStyle(isSelected(icon) ? AimPalette.cream : AimPalette.muted)
                .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .disabled(isChangingIcon || isSelected(icon))
          .accessibilityLabel("Switch to the \(icon.displayName) icon")
          .accessibilityAddTraits(isSelected(icon) ? .isSelected : [])
        }
      }
      .padding(.vertical, 4)

      if !UIApplication.shared.supportsAlternateIcons {
        Text("This device can't switch app icons.")
          .font(.caption)
          .foregroundStyle(AimPalette.muted)
      }
    }
    .listRowBackground(AimPalette.inkRaised)
    .alert("Couldn't Switch Icons", isPresented: $showError) {
      Button("OK") {}
    } message: {
      Text(errorMessage)
    }
    .onAppear {
      selectedIconName = UIApplication.shared.alternateIconName
    }
  }

  private func isSelected(_ icon: AppIconOption) -> Bool {
    selectedIconName == icon.alternateIconName
  }

  private func select(_ icon: AppIconOption) {
    guard UIApplication.shared.supportsAlternateIcons else {
      errorMessage = "This device can't switch app icons."
      showError = true
      return
    }

    isChangingIcon = true
    UIApplication.shared.setAlternateIconName(icon.alternateIconName) { error in
      Task { @MainActor in
        isChangingIcon = false

        if let error {
          errorMessage = error.localizedDescription
          showError = true
          selectedIconName = UIApplication.shared.alternateIconName
          return
        }

        selectedIconName = UIApplication.shared.alternateIconName
        if let session = StrategyManager.shared.activeSession {
          LiveActivityManager.shared.updateSessionActivity(session: session)
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
      }
    }
  }
}

#Preview {
  Form {
    AppIconPicker()
  }
  .environmentObject(ThemeManager.shared)
}
