import FamilyControls
import SwiftData
import SwiftUI

struct SettingsView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var context
  @EnvironmentObject var themeManager: ThemeManager
  @EnvironmentObject var requestAuthorizer: RequestAuthorizer
  @EnvironmentObject var strategyManager: StrategyManager

  @AppStorage(AimAppearance.storageKey) private var appearanceRaw = AimAppearance.system.rawValue
  @State private var showResetBlockingAlert = false
  @State private var showDebugView = false

  private var appVersion: String {
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
      ?? "1.0"
  }

  var body: some View {
    NavigationStack {
      Form {
        Section("Theme") {
          HStack {
            AimGlyph(systemName: "paintpalette", size: 36)

            VStack(alignment: .leading, spacing: 2) {
              Text("Appearance")
                .font(.aimDisplay(16, weight: .semibold))
                .foregroundStyle(AimPalette.cream)
              Text("Pick how Aim looks")
                .font(.caption)
                .foregroundStyle(AimPalette.muted)
            }
          }
          .padding(.vertical, 8)

          Picker("Theme Color", selection: $themeManager.selectedColorName) {
            ForEach(ThemeManager.availableColors, id: \.name) { colorOption in
              HStack {
                Circle()
                  .fill(colorOption.color)
                  .frame(width: 20, height: 20)
                Text(colorOption.name)
              }
              .tag(colorOption.name)
            }
          }
          .foregroundStyle(AimPalette.cream)
          .tint(AimPalette.muted)
          .onChange(of: themeManager.selectedColorName) { _, _ in
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
          }

          Picker("Mode", selection: $appearanceRaw) {
            ForEach(AimAppearance.allCases) { mode in
              Text(mode.title).tag(mode.rawValue)
            }
          }
          .pickerStyle(.segmented)
          .padding(.vertical, 4)
          .onChange(of: appearanceRaw) { _, _ in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
          }
        }
        .listRowBackground(AimPalette.inkRaised)

        AppIconPicker()

        Section("Help and Fixes") {
          NavigationLink {
            HelpCenterView()
          } label: {
            VStack(alignment: .leading, spacing: 2) {
              Text("Help Center")
                .foregroundStyle(AimPalette.cream)
              Text("Setup guides, lost tags and common questions")
                .font(.caption)
                .foregroundStyle(AimPalette.muted)
            }
          }

          Link(destination: AimInfo.supportMailURL()) {
            HStack {
              VStack(alignment: .leading, spacing: 2) {
                Text("Contact Support")
                  .foregroundStyle(AimPalette.cream)
                Text(AimInfo.supportEmail)
                  .font(.caption)
                  .foregroundStyle(AimPalette.muted)
              }
              Spacer()
              Image(systemName: "envelope")
                .foregroundStyle(AimPalette.muted)
            }
          }

          HStack {
            Text("Debug Mode")
              .foregroundStyle(AimPalette.cream)
            Spacer()
            Image(systemName: "chevron.right")
              .foregroundStyle(AimPalette.muted)
              .font(.caption)
          }
          .onTapGesture {
            showDebugView = true
          }

          if !strategyManager.isBlocking {
            Button {
              showResetBlockingAlert = true
            } label: {
              Text("Clear Stuck Blocks")
                .foregroundStyle(themeManager.themeColor)
            }
          }
        }
        .listRowBackground(AimPalette.inkRaised)

        Section("About") {
          HStack {
            Text("Version")
              .foregroundStyle(AimPalette.cream)
            Spacer()
            Text("v\(appVersion)")
              .foregroundStyle(AimPalette.muted)
          }

          Link(destination: AimInfo.repoURL) {
            HStack(spacing: 12) {
              VStack(alignment: .leading, spacing: 2) {
                Text("Made by \(AimInfo.ownerName)")
                  .foregroundStyle(AimPalette.cream)
                Text("MIT License · Star Aim on GitHub")
                  .font(.footnote)
                  .foregroundStyle(AimPalette.muted)
              }
              Spacer()
              Image(systemName: "star.fill")
                .foregroundStyle(.yellow)
              Image(systemName: "arrow.up.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AimPalette.faint)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
          }
          .accessibilityLabel("Made by \(AimInfo.ownerName), MIT License. Star Aim on GitHub")

          HStack {
            Text("Screen Time Permission")
              .foregroundStyle(AimPalette.cream)
            Spacer()
            HStack(spacing: 8) {
              Circle()
                .fill(requestAuthorizer.getAuthorizationStatus() == .approved ? .green : .red)
                .frame(width: 8, height: 8)
              Text(
                requestAuthorizer.getAuthorizationStatus() == .approved
                  ? "Allowed" : "Not Allowed"
              )
              .foregroundStyle(AimPalette.muted)
              .font(.subheadline)
            }
          }

        }
        .listRowBackground(AimPalette.inkRaised)

        Section {
          ForEach(TagStores.available()) { store in
            Link(destination: store.url) {
              HStack {
                VStack(alignment: .leading, spacing: 2) {
                  Text(store.name)
                    .foregroundStyle(AimPalette.cream)
                  Text(store.detail)
                    .font(.caption)
                    .foregroundStyle(AimPalette.muted)
                }
                Spacer()
                Image(systemName: "arrow.up.right.square")
                  .foregroundStyle(AimPalette.muted)
              }
            }
          }
        } header: {
          Text("Order NFC Tags")
        } footer: {
          Text("Search for \(TagStores.searchTerm). Stores open for your country.")
            .foregroundStyle(AimPalette.faint)
        }
        .listRowBackground(AimPalette.inkRaised)

      }
      .scrollContentBackground(.hidden)
      .aimBackground()
      .navigationTitle("Settings")
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(action: { dismiss() }) {
            Image(systemName: "xmark")
          }
          .accessibilityLabel("Close")
        }
      }
      .alert("Clear Stuck Blocks?", isPresented: $showResetBlockingAlert) {
        Button("Cancel", role: .cancel) {}
        Button("Clear Blocks", role: .destructive) {
          strategyManager.resetBlockingState(context: context)
        }
      } message: {
        Text(
          "Removes leftover blocks on this iPhone and your synced Mac. Profiles and history stay as they are."
        )
      }
      .sheet(isPresented: $showDebugView) {
        DebugView()
      }
    }
  }
}

#Preview {
  SettingsView()
    .environmentObject(ThemeManager.shared)
    .environmentObject(RequestAuthorizer())
    .environmentObject(StrategyManager.shared)
    .modelContainer(for: BlockedProfiles.self, inMemory: true)
}
