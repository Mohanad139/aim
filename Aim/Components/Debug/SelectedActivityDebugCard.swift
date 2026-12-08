import FamilyControls
import SwiftUI

struct SelectedActivityDebugCard: View {
  let selection: FamilyActivitySelection

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      // Counts
      Group {
        DebugRow(label: "App Count", value: "\(selection.applications.count)")
        DebugRow(label: "Category Count", value: "\(selection.categories.count)")
        DebugRow(label: "Domain Count", value: "\(selection.webDomains.count)")
      }

      // Applications Detail
      if !selection.applications.isEmpty {
        Divider()
        VStack(alignment: .leading, spacing: 4) {
          Text("Applications:")
            .font(.caption)
            .foregroundColor(.secondary)
          Text("Apps chosen: \(selection.applications.count)")
            .font(.caption)
            .foregroundColor(.primary)
        }
      }

      // Categories Detail
      if !selection.categories.isEmpty {
        Divider()
        VStack(alignment: .leading, spacing: 4) {
          Text("Categories:")
            .font(.caption)
            .foregroundColor(.secondary)
          Text("Categories chosen: \(selection.categories.count)")
            .font(.caption)
            .foregroundColor(.primary)
        }
      }

      // Web Domains Detail
      if !selection.webDomains.isEmpty {
        Divider()
        VStack(alignment: .leading, spacing: 4) {
          Text("Domains:")
            .font(.caption)
            .foregroundColor(.secondary)
          Text("Domains chosen: \(selection.webDomains.count)")
            .font(.caption)
            .foregroundColor(.primary)
        }
      }
    }
  }
}

#Preview {
  SelectedActivityDebugCard(selection: FamilyActivitySelection())
    .padding()
}
