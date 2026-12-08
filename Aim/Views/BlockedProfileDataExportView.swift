import SwiftData
import SwiftUI

struct BlockedProfileDataExportView: View {
  @EnvironmentObject var themeManager: ThemeManager

  @Environment(\.modelContext) private var context

  @Query(sort: [
    SortDescriptor(\BlockedProfiles.order, order: .forward),
    SortDescriptor(\BlockedProfiles.createdAt, order: .reverse),
  ]) private
    var profiles: [BlockedProfiles]

  @State private var selectedProfileIDs: Set<UUID> = []
  @State private var sortDirection: DataExportSortDirection = .ascending
  @State private var timeZone: DataExportTimeZone = .utc

  @State private var isExportPresented: Bool = false
  @State private var exportDocument: CSVDocument = .init(text: "")
  @State private var isGenerating: Bool = false
  @State private var errorMessage: String? = nil

  private var isExportDisabled: Bool {
    isGenerating || selectedProfileIDs.isEmpty
  }

  private var defaultFilename: String {
    let timestamp = Int(Date().timeIntervalSince1970)
    return "aim_sessions_\(timestamp)"
  }

  var body: some View {
    NavigationStack {
      Form {
        Section(header: Text("Profiles")) {
          if profiles.isEmpty {
            Text("You have no profiles yet")
              .foregroundStyle(AimPalette.muted)
          } else {
            ForEach(profiles) { profile in
              let isSelected = selectedProfileIDs.contains(profile.id)
              HStack {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                  .foregroundStyle(isSelected ? themeManager.themeColor : AimPalette.faint)
                Text(profile.name)
                  .foregroundStyle(AimPalette.cream)
                Spacer()
              }
              .contentShape(Rectangle())
              .onTapGesture { toggleSelection(for: profile.id) }
              .accessibilityAddTraits(.isButton)
            }
          }
        }
        .listRowBackground(AimPalette.inkRaised)

        Section(
          header: Text("Sorting"),
          footer: Text("Sessions in the CSV are sorted by when they started.")
        ) {
          Picker("Sort order", selection: $sortDirection) {
            Text("Oldest first").tag(DataExportSortDirection.ascending)
            Text("Newest first").tag(DataExportSortDirection.descending)
          }
          .pickerStyle(.menu)
        }
        .listRowBackground(AimPalette.inkRaised)

        Section(
          header: Text("Date & Time"),
          footer: Text(
            "Pick a time format for the export. UTC reads the same in any tool. Local follows your device's time zone. Every timestamp is ISO 8601."
          )
        ) {
          Picker("Time zone", selection: $timeZone) {
            Text("UTC").tag(DataExportTimeZone.utc)
            Text("Local").tag(DataExportTimeZone.local)
          }
          .pickerStyle(.menu)
        }
        .listRowBackground(AimPalette.inkRaised)

        ActionButton(
          title: "Save CSV File",
          backgroundColor: themeManager.themeColor,
          isLoading: isGenerating,
          isDisabled: isExportDisabled
        ) {
          generateAndExport()
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
      }
      .scrollContentBackground(.hidden)
      .aimBackground()
      .navigationTitle("Export Data")
      .navigationBarTitleDisplayMode(.inline)
      .fileExporter(
        isPresented: $isExportPresented,
        document: exportDocument,
        contentType: .commaSeparatedText,
        defaultFilename: defaultFilename,
        onCompletion: { result in
          if case .failure(let error) = result {
            errorMessage = error.localizedDescription
          }
        }
      )
      .alert(
        "Couldn't Export",
        isPresented: Binding(
          get: { errorMessage != nil },
          set: { if !$0 { errorMessage = nil } }
        )
      ) {
        Button("OK", role: .cancel) { errorMessage = nil }
      } message: {
        Text(errorMessage ?? "Something went wrong.")
      }
    }
  }

  private func toggleSelection(for id: UUID) {
    if selectedProfileIDs.contains(id) {
      selectedProfileIDs.remove(id)
    } else {
      selectedProfileIDs.insert(id)
    }
  }

  private func generateAndExport() {
    isGenerating = true
    do {
      let csv = try DataExporter.exportSessionsCSV(
        forProfileIDs: Array(selectedProfileIDs),
        in: context,
        sortDirection: sortDirection,
        timeZone: timeZone
      )
      exportDocument = CSVDocument(text: csv)
      isExportPresented = true
    } catch {
      errorMessage = error.localizedDescription
    }
    isGenerating = false
  }
}

#Preview {
  BlockedProfileDataExportView()
    .modelContainer(for: [BlockedProfiles.self, BlockedProfileSession.self], inMemory: true)
}
