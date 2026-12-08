import SwiftData
import SwiftUI

enum ProfilePasswordMode: String, Identifiable {
  case setup
  case unlock
  case change

  var id: String { rawValue }

  var title: String {
    switch self {
    case .setup: return "Guard This Profile"
    case .unlock: return "Ask Someone You Trust"
    case .change: return "Set a Different Password"
    }
  }

  var buttonTitle: String {
    switch self {
    case .setup: return "Lock With Password"
    case .unlock: return "Unlock"
    case .change: return "Save Password"
    }
  }
}

struct ProfilePasswordView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var modelContext
  @Environment(\.scenePhase) private var scenePhase
  @EnvironmentObject private var themeManager: ThemeManager
  @EnvironmentObject private var strategyManager: StrategyManager

  let profile: BlockedProfiles
  let mode: ProfilePasswordMode
  var authorization: ProfileEditAuthorization? = nil
  var onUnlock: (ProfileEditAuthorization) -> Void = { _ in }

  @State private var password = ""
  @State private var confirmation = ""
  @State private var errorMessage: String?
  @State private var operation: Task<Void, Never>?
  @FocusState private var focusedField: Field?

  private enum Field {
    case password
    case confirmation
  }

  private var isUnlocking: Bool { mode == .unlock }
  private var isWorking: Bool { operation != nil }
  private var isBlocking: Bool { strategyManager.activeSession?.isActive == true }
  private var canSubmit: Bool {
    ProfileLockUtil.isValidPassword(password)
      && (isUnlocking || password == confirmation)
      && !isBlocking
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          VStack(spacing: 12) {
            AimGlyph(systemName: isUnlocking ? "lock.open" : "lock", size: 72)
              .frame(maxWidth: .infinity)

            Text(mode.title)
              .font(.aimDisplay(20))
              .foregroundStyle(AimPalette.cream)
              .multilineTextAlignment(.center)

            Text(description)
              .font(.subheadline)
              .foregroundStyle(AimPalette.muted)
              .multilineTextAlignment(.center)
              .fixedSize(horizontal: false, vertical: true)
          }
          .padding(.horizontal, 8)
          .padding(.vertical, 12)
        }
        .listRowBackground(AimPalette.inkRaised)

        passwordFields

        if let errorMessage {
          Section {
            Text(errorMessage)
              .font(.subheadline)
              .foregroundStyle(.red)
              .accessibilityIdentifier("profilePasswordError")
          }
          .listRowBackground(AimPalette.inkRaised)
        }

        Section {
          ActionButton(
            title: mode.buttonTitle,
            backgroundColor: themeManager.themeColor,
            iconName: isUnlocking ? "lock.open" : "lock",
            isLoading: isWorking,
            isDisabled: !canSubmit,
            action: submit
          )
          .accessibilityIdentifier("profilePasswordSubmit")
          .listRowInsets(EdgeInsets())
          .listRowBackground(Color.clear)
        } footer: {
          Text(protectionNote)
            .font(.footnote)
            .foregroundStyle(AimPalette.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .fixedSize(horizontal: false, vertical: true)
        }
      }
      .scrollContentBackground(.hidden)
      .aimBackground()
      .scrollDismissesKeyboard(.interactively)
      .navigationTitle(isUnlocking ? "Unlock This Profile" : "Password Lock")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(action: { dismiss() }) {
            Image(systemName: "xmark")
          }
          .accessibilityLabel("Cancel")
        }

      }
      .onChange(of: password) { _, _ in errorMessage = nil }
      .onChange(of: confirmation) { _, _ in errorMessage = nil }
      .onChange(of: scenePhase) { _, phase in
        if phase == .background {
          cancelOperation()
          dismiss()
        }
      }
      .onChange(of: isBlocking) { _, blocking in
        if blocking {
          cancelOperation()
          dismiss()
        }
      }
      .onDisappear { cancelOperation() }
    }
  }

  private var description: String {
    if isUnlocking {
      return "Type the password for \(profile.name) to edit it. The person who set it can help."
    }
    return
      "Hand your phone to someone you trust to set a password for \(profile.name). Editing, duplicating, or deleting it will need that password."
  }

  private var protectionNote: String {
    isUnlocking
      ? "Closing the editor or leaving the app locks it again."
      : "A lost password can’t be recovered, so the person who sets it should keep it safe."
  }

  private var passwordFields: some View {
    Group {
      Section {
        SecureField("Password", text: $password)
          .textContentType(.none)
          .textInputAutocapitalization(.never)
          .autocorrectionDisabled()
          .focused($focusedField, equals: .password)
          .submitLabel(isUnlocking ? .go : .next)
          .onSubmit {
            if isUnlocking { submit() } else { focusedField = .confirmation }
          }
          .accessibilityIdentifier("profilePassword")
      } header: {
        Text(isUnlocking ? "Password" : "New password")
      } footer: {
        Text("\(password.count) of \(ProfileLockUtil.maximumPasswordLength) characters")
          .font(.caption)
          .foregroundStyle(
            password.count > ProfileLockUtil.maximumPasswordLength ? .red : .secondary)
      }

      if !isUnlocking {
        Section {
          SecureField("Type it once more", text: $confirmation)
            .textContentType(.none)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($focusedField, equals: .confirmation)
            .submitLabel(.go)
            .onSubmit { submit() }
            .accessibilityIdentifier("profilePasswordConfirmation")
        } header: {
          Text("Repeat password")
        } footer: {
          if !confirmation.isEmpty && password != confirmation {
            Text("The two passwords are different.")
              .font(.caption)
              .foregroundStyle(AimPalette.muted)
          }
        }
      }
    }
    .listRowBackground(AimPalette.inkRaised)
    .disabled(isWorking)
    .privacySensitive()
  }

  private func submit() {
    guard canSubmit, !isWorking else { return }
    focusedField = nil
    errorMessage = nil
    let enteredPassword = password
    let previousCredential = profile.editLockCredential

    operation = Task { @MainActor in
      defer { operation = nil }
      do {
        if isUnlocking {
          let unlocked = try await ProfileLockUtil.unlock(profile, password: enteredPassword)
          guard !isBlocking else { return }
          onUnlock(unlocked)
        } else {
          let credential = try await Task.detached(priority: .userInitiated) {
            try ProfileLockUtil.createCredential(password: enteredPassword)
          }.value
          try Task.checkCancellation()
          guard !isBlocking, profile.editLockCredential == previousCredential else {
            throw ProfileLockError.unlockRequired
          }
          try ProfileLockUtil.setCredential(
            credential, for: profile, in: modelContext, authorization: authorization
          )
        }
        password = ""
        confirmation = ""
        dismiss()
      } catch is CancellationError {
        return
      } catch {
        errorMessage = error.localizedDescription
      }
    }
  }

  private func cancelOperation() {
    operation?.cancel()
    password = ""
    confirmation = ""
  }
}

#Preview("Set Password") {
  ProfilePasswordView(profile: BlockedProfiles(name: "Deep Work"), mode: .setup)
    .environmentObject(ThemeManager())
    .environmentObject(StrategyManager())
    .modelContainer(for: BlockedProfiles.self, inMemory: true)
}

#Preview("Unlock") {
  ProfilePasswordView(profile: BlockedProfiles(name: "Deep Work"), mode: .unlock)
    .environmentObject(ThemeManager())
    .environmentObject(StrategyManager())
    .modelContainer(for: BlockedProfiles.self, inMemory: true)
}
