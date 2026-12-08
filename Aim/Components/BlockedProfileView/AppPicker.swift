import FamilyControls
import SwiftUI

struct AppPicker: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let stateUpdateTimer = Timer.publish(every: 1, on: .main, in: .common)
    .autoconnect()

  @Binding var selection: FamilyActivitySelection
  @Binding var isPresented: Bool

  var allowMode: Bool = false

  @State private var updateFlag: Bool = false
  @State private var refreshID: UUID = UUID()
  @State private var showLimitInfo: Bool = false
  @State private var showLimitAlert: Bool = false

  private var selectedCount: Int {
    return FamilyActivityUtil.countSelectedActivities(selection, allowMode: allowMode)
  }

  private var detailedMessage: String {
    return allowMode
      ? "Every app in a chosen category counts toward Apple's cap of 50."
      : "Pick up to 50 apps or categories. A category counts as one."
  }

  private var isOverLimit: Bool {
    return selectedCount > 50
  }

  private func handleDone() {
    if isOverLimit {
      showLimitAlert = true
    } else {
      isPresented = false
    }
  }

  var body: some View {
    NavigationStack {
      ZStack {
        Text(verbatim: "Refreshing view state to work around an iOS issue.")
          .foregroundStyle(.clear)
          .accessibilityHidden(true)
          .opacity(updateFlag ? 1 : 0)

        FamilyActivityPicker(selection: $selection)
          .id(refreshID)
      }
      .aimBackground()
      .tint(themeManager.themeColor)
      .onReceive(stateUpdateTimer) { _ in
        updateFlag.toggle()
      }
      .navigationBarTitleDisplayMode(.inline)
      .toolbarBackground(AimPalette.ink, for: .navigationBar)
      .toolbarBackground(.visible, for: .navigationBar)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(action: { refreshID = UUID() }) {
            Image(systemName: "arrow.clockwise")
          }
          .accessibilityLabel("Refresh")
        }

        ToolbarItem(placement: .principal) {
          Button(action: { showLimitInfo = true }) {
            HStack(spacing: 5) {
              Text("\(selectedCount)")
                .fontWeight(.semibold)
                .foregroundStyle(isOverLimit ? Color.red : themeManager.themeColor)

              Text("/ 50")
                .foregroundStyle(AimPalette.muted)

              Image(systemName: "info.circle")
                .font(.caption)
                .foregroundStyle(isOverLimit ? Color.red : themeManager.themeColor)
            }
            .font(.subheadline)
            .monospacedDigit()
          }
          .accessibilityLabel("\(selectedCount) of 50 picked")
          .accessibilityHint("Explains the 50 item cap")
        }

        ToolbarItem(placement: .topBarTrailing) {
          Button(action: handleDone) {
            Image(systemName: "checkmark")
          }
          .accessibilityLabel("Done")
        }
      }
      .alert("Apple Caps This at 50", isPresented: $showLimitInfo) {
        Button("OK", role: .cancel) {}
      } message: {
        Text(detailedMessage)
      }
      .alert("More Than 50 Apps", isPresented: $showLimitAlert) {
        Button("Cancel", role: .cancel) {}
        Button("OK") {
          isPresented = false
        }
      } message: {
        Text(
          "You picked more than 50 apps and sites. Apple only allows 50, so blocking may not work as expected."
        )
      }
    }
  }
}

#if DEBUG
  struct AppPicker_Previews: PreviewProvider {
    static var previews: some View {
      AppPicker(
        selection: .constant(FamilyActivitySelection()),
        isPresented: .constant(true)
      )
      .environmentObject(ThemeManager.shared)
    }
  }
#endif
