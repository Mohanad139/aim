import SwiftUI
import UIKit

struct StartProfilePickerView: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var themeManager: ThemeManager

  let profiles: [BlockedProfiles]
  let isBlocking: Bool
  let activeSessionProfileId: UUID?
  let startingProfileId: UUID?
  let onGoTapped: (BlockedProfiles) -> Void

  @State private var selectedProfileId: UUID?

  init(
    profiles: [BlockedProfiles],
    isBlocking: Bool,
    activeSessionProfileId: UUID?,
    startingProfileId: UUID? = nil,
    onGoTapped: @escaping (BlockedProfiles) -> Void
  ) {
    self.profiles = profiles
    self.isBlocking = isBlocking
    self.activeSessionProfileId = activeSessionProfileId
    self.startingProfileId = startingProfileId
    self.onGoTapped = onGoTapped
    _selectedProfileId = State(
      initialValue: profiles.first(where: { $0.id == startingProfileId })?.id ?? profiles.first?.id)
  }

  private var selectedProfile: BlockedProfiles? {
    guard let selectedProfileId else { return nil }
    return profiles.first(where: { $0.id == selectedProfileId })
  }

  private var canGo: Bool {
    selectedProfile != nil && !isBlocking
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        if profiles.isEmpty {
          EmptyView(
            iconName: "person.crop.circle.badge.plus",
            headingText: "Make a profile first, then start a session"
          )
          .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
          ScrollView {
            VStack(spacing: 10) {
              if isBlocking {
                activeSessionNotice
              }

              ForEach(profiles) { profile in
                StartProfilePickerRow(
                  profile: profile,
                  isSelected: profile.id == selectedProfileId,
                  isActive: profile.id == activeSessionProfileId,
                  onTap: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.74)) {
                      selectedProfileId = profile.id
                    }
                  }
                )
              }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
          }
        }

        goButton
      }
      .padding(.top, 30)
      .aimBackground()

      .onChange(of: profiles) { _, newProfiles in
        if selectedProfile == nil {
          withAnimation(.spring(response: 0.28, dampingFraction: 0.74)) {
            selectedProfileId = newProfiles.first?.id
          }
        }
      }
      .onChange(of: startingProfileId) { _, newValue in
        if let newValue, profiles.contains(where: { $0.id == newValue }) {
          withAnimation(.spring(response: 0.28, dampingFraction: 0.74)) {
            selectedProfileId = newValue
          }
        }
      }
    }
  }

  private var activeSessionNotice: some View {
    HStack(spacing: 10) {
      AimGlyph(systemName: "lock", size: 32)

      Text("Another profile is running. End it to start this one.")
        .font(.subheadline)
        .foregroundStyle(AimPalette.muted)
        .fixedSize(horizontal: false, vertical: true)

      Spacer(minLength: 0)
    }
    .aimCard(padding: 14, radius: 18)
  }

  private var goButton: some View {
    VStack(spacing: 8) {
      SessionPrimaryButton(
        title: "Go",
        systemImage: "scope",
        isDisabled: !canGo,
        accessibilityLabel: "Start the chosen profile",
        haptic: false,
        action: goTapped
      )
    }
    .padding(.horizontal, 16)
    .padding(.top, 10)
    .padding(.bottom, 16)
  }

  private func goTapped() {
    guard let selectedProfile, !isBlocking else { return }
    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    onGoTapped(selectedProfile)
    dismiss()
  }
}

private struct PickerRowButtonStyle: ButtonStyle {
  let isSelected: Bool

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? 0.97 : (isSelected ? 1.015 : 1))
      .animation(
        .spring(response: 0.22, dampingFraction: 0.72),
        value: configuration.isPressed
      )
      .animation(
        .spring(response: 0.28, dampingFraction: 0.78),
        value: isSelected
      )
  }
}

private struct StartProfilePickerRow: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let profile: BlockedProfiles
  let isSelected: Bool
  let isActive: Bool
  let onTap: () -> Void

  var body: some View {
    Button(action: onTap) {
      ProfileSummaryRow(
        profile: profile,
        isActive: isActive,
        metadata: .appsAndDomains,
        showsStatusLine: true
      ) {
        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
          .font(.system(size: 22, weight: .semibold))
          .foregroundStyle(isSelected ? themeManager.themeColor : AimPalette.faint)
      }
      .aimCard(padding: 14, radius: 18, highlighted: isSelected)
    }
    .buttonStyle(PickerRowButtonStyle(isSelected: isSelected))
    .animation(.spring(response: 0.28, dampingFraction: 0.78), value: isSelected)
  }
}

#Preview {
  StartProfilePickerView(
    profiles: [
      BlockedProfiles(name: "Work"),
      BlockedProfiles(name: "Study"),
    ],
    isBlocking: false,
    activeSessionProfileId: nil,
    onGoTapped: { _ in }
  )
  .environmentObject(ThemeManager.shared)
}
