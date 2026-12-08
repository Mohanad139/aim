import SwiftUI

struct DomainPicker: View {
  @EnvironmentObject var themeManager: ThemeManager

  @Binding var domains: [String]
  @Binding var isPresented: Bool

  var allowMode: Bool = false

  @State private var newDomain: String = ""
  @State private var showingError: Bool = false
  @State private var errorMessage: String = ""

  private let maxDomains = 50

  private var message: String {
    return allowMode
      ? "Apple caps this at 50 domains. Add the ones you still want to reach during sessions."
      : "Apple caps this at 50 domains. Add the ones you want blocked during sessions."
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          HStack {
            TextField("Domain, like example.com", text: $newDomain)
              .autocapitalization(.none)
              .keyboardType(.URL)
              .textContentType(.URL)
              .onSubmit {
                addDomain()
              }

            Button(action: addDomain) {
              Image(systemName: "plus.circle.fill")
                .foregroundStyle(themeManager.themeColor)
                .font(.title2)
            }
            .disabled(newDomain.isEmpty || domains.count >= maxDomains)
          }
        } header: {
          Text("Add Domain")
        } footer: {
          Text(
            "Type a domain such as reddit.com or youtube.com. Every page under it, like reddit.com/r/popular, is \(allowMode ? "allowed" : "blocked") too."
          )
          .font(.caption)
        }
        .listRowBackground(AimPalette.inkRaised)

        Section {
          ForEach(domains, id: \.self) { domain in
            Text(domain)
              .font(.subheadline)
          }
          .onDelete(perform: deleteDomains)

          if domains.isEmpty {
            Text("No domains yet")
              .foregroundStyle(AimPalette.muted)
              .font(.subheadline)
          }
        } header: {
          HStack {
            Text(allowMode ? "Domains You Allow" : "Domains You Block")
            Spacer()
            Text("\(domains.count)/\(maxDomains)")
              .foregroundStyle(AimPalette.muted)
          }
        } footer: {
          VStack(alignment: .leading, spacing: 4) {
            Text(message)
              .font(.caption)

            if domains.count >= maxDomains {
              Text("⚠️ You've hit Apple's cap of 50 domains")
                .font(.caption)
                .foregroundStyle(themeManager.themeColor)
            }
          }
        }
        .listRowBackground(AimPalette.inkRaised)
      }
      .scrollContentBackground(.hidden)
      .aimBackground()
      .navigationTitle(allowMode ? "Domains to Allow" : "Domains to Block")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button(action: { isPresented = false }) {
            Image(systemName: "checkmark")
          }
          .accessibilityLabel("Done")
        }
      }
      .alert("Error", isPresented: $showingError) {
        Button("OK") {}
      } message: {
        Text(errorMessage)
      }
    }
  }

  private func addDomain() {
    let trimmedDomain = newDomain.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

    guard !trimmedDomain.isEmpty else {
      showError("Type a domain first")
      return
    }

    guard domains.count < maxDomains else {
      showError("You can add up to \(maxDomains) domains")
      return
    }

    guard !domains.contains(trimmedDomain) else {
      showError("That domain is already on the list")
      return
    }

    guard isValidDomain(trimmedDomain) else {
      showError(
        "Use just the domain, without https:// or www. (like google.com or reddit.com)"
      )
      return
    }

    domains.append(trimmedDomain)
    newDomain = ""
  }

  private func deleteDomains(at offsets: IndexSet) {
    domains.remove(atOffsets: offsets)
  }

  private func showError(_ message: String) {
    errorMessage = message
    showingError = true
  }

  private func isValidDomain(_ domain: String) -> Bool {
    // Basic domain validation
    let domainRegex =
      #"^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$"#
    let predicate = NSPredicate(format: "SELF MATCHES %@", domainRegex)

    // Additional checks
    guard domain.count <= 253 else { return false }  // Max domain length
    guard !domain.hasPrefix(".") && !domain.hasSuffix(".") else { return false }
    guard !domain.contains("..") else { return false }  // No consecutive dots
    guard domain.contains(".") else { return false }  // Must have at least one dot

    return predicate.evaluate(with: domain)
  }
}

#Preview {
  @Previewable @State var domains: [String] = ["example.com", "test.org"]

  VStack(spacing: 20) {
    DomainPicker(
      domains: $domains,
      isPresented: .constant(true)
    )

    DomainPicker(
      domains: $domains,
      isPresented: .constant(true),
      allowMode: true
    )
  }
}
